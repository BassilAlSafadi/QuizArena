import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quiz_arena/core/utils/week_id.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

/// Cloud Firestore (free Spark plan, no Cloud Functions).
///
/// Collections
///  - players/{uid}                         player profile
///  - scores/{eventId}                      one doc per finished game (idempotency marker)
///  - leaderboard_global/{uid}              total score + games
///  - leaderboard_weekly/{weekId}/players/{uid}   best score of the week
///  - challenges/{id}  (+ attempts/{uid})   exact question set of a friend challenge
///  - packs/{id}                            shared custom question packs
class FirestoreDataSource {
  final FirebaseFirestore _db;
  FirestoreDataSource([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  // ---------- profiles ----------

  /// Profiles are readable by every signed-in player, so they hold no email.
  Future<void> upsertProfile({required String uid, required String name}) =>
      _db.collection('players').doc(uid).set({
        'nickname': name,
        'nicknameLower': name.toLowerCase(),
        'email': FieldValue.delete(), // removes the field older versions wrote
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  /// The player using this nickname (case-insensitive), or null.
  Future<({String uid, String nickname})?> findPlayerByNickname(String nickname) async {
    final snap = await _db
        .collection('players')
        .where('nicknameLower', isEqualTo: nickname.trim().toLowerCase())
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final d = snap.docs.first;
    return (uid: d.id, nickname: (d.data()['nickname'] ?? nickname).toString());
  }

  // ---------- scores / leaderboards ----------

  /// Uploads a finished game. Safe to retry: the event id is a device-generated
  /// UUID, and the transaction does nothing when `scores/{eventId}` exists, so a
  /// score is never counted twice.
  Future<void> submitScore({
    required String eventId,
    required String uid,
    required String name,
    required int score,
    required Map<String, dynamic> details,
    required DateTime playedAt,
  }) {
    final scoreRef = _db.collection('scores').doc(eventId);
    final globalRef = _db.collection('leaderboard_global').doc(uid);
    final week = weekId(playedAt);
    final weeklyRef =
        _db.collection('leaderboard_weekly').doc(week).collection('players').doc(uid);

    return _db.runTransaction((tx) async {
      final existing = await tx.get(scoreRef);
      if (existing.exists) return; // duplicate upload
      final global = await tx.get(globalRef);
      final weekly = await tx.get(weeklyRef);

      tx.set(scoreRef, {
        'uid': uid,
        'name': name,
        'score': score,
        'weekId': week,
        'playedAt': Timestamp.fromDate(playedAt),
        ...details,
      });
      final g = global.data();
      tx.set(globalRef, {
        'name': name,
        'totalScore': ((g?['totalScore'] as int?) ?? 0) + score,
        'games': ((g?['games'] as int?) ?? 0) + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final best = (weekly.data()?['bestScore'] as int?) ?? 0; // keep best weekly score
      tx.set(weeklyRef, {
        'name': name,
        'bestScore': score > best ? score : best,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<List<LeaderboardEntry>> fetchGlobalLeaderboard({int limit = 50}) async {
    final snap = await _db
        .collection('leaderboard_global')
        .orderBy('totalScore', descending: true)
        .limit(limit)
        .get();
    return [
      for (final d in snap.docs)
        LeaderboardEntry(
          name: (d['name'] ?? 'Player').toString(),
          score: (d['totalScore'] as int?) ?? 0,
          games: (d['games'] as int?) ?? 1,
        ),
    ];
  }

  Future<List<LeaderboardEntry>> fetchWeeklyLeaderboard(DateTime now, {int limit = 50}) async {
    final snap = await _db
        .collection('leaderboard_weekly')
        .doc(weekId(now))
        .collection('players')
        .orderBy('bestScore', descending: true)
        .limit(limit)
        .get();
    return [
      for (final d in snap.docs)
        LeaderboardEntry(
            name: (d['name'] ?? 'Player').toString(), score: (d['bestScore'] as int?) ?? 0),
    ];
  }

  // ---------- friend challenges ----------

  /// Stores the exact question set so the friend plays the same questions.
  Future<String> createChallenge({
    required String creatorUid,
    required String creatorName,
    required String category,
    required String difficulty,
    required List<QuizQuestion> questions,
    required String toUid,
    required String toName,
    required int creatorScore,
  }) async {
    final ref = _db.collection('challenges').doc();
    await ref.set({
      'creatorUid': creatorUid,
      'creatorName': creatorName,
      'toUid': toUid,
      'toName': toName,
      'creatorScore': creatorScore,
      'category': category,
      'difficulty': difficulty,
      'questions': questions.map((q) => q.toJson()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<Map<String, dynamic>?> fetchChallenge(String id) async {
    final doc = await _db.collection('challenges').doc(id).get();
    return doc.data();
  }

  /// Challenges this player created ([sent]) or was invited to, newest first.
  Future<List<Map<String, dynamic>>> fetchChallenges(String uid, {required bool sent}) async {
    final snap = await _db
        .collection('challenges')
        .where(sent ? 'creatorUid' : 'toUid', isEqualTo: uid)
        .limit(50)
        .get();
    final list = [
      for (final d in snap.docs)
        {
          'id': d.id,
          ...d.data(),
          'createdAtDate': (d.data()['createdAt'] as Timestamp?)?.toDate(),
        },
    ];
    DateTime date(Map<String, dynamic> m) =>
        m['createdAtDate'] as DateTime? ?? DateTime.now();
    return list..sort((a, b) => date(b).compareTo(date(a)));
  }

  /// Score of a player's attempt at a challenge, or null if not played yet.
  Future<int?> fetchAttemptScore(String challengeId, String uid) async {
    final doc = await _db
        .collection('challenges')
        .doc(challengeId)
        .collection('attempts')
        .doc(uid)
        .get();
    return doc.data()?['score'] as int?;
  }

  /// Only the first completed attempt of a player counts. Returns false when
  /// this player already has an attempt.
  Future<bool> submitChallengeAttempt({
    required String challengeId,
    required String uid,
    required String name,
    required int score,
  }) {
    final ref = _db.collection('challenges').doc(challengeId).collection('attempts').doc(uid);
    return _db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return false;
      tx.set(ref, {'name': name, 'score': score, 'completedAt': FieldValue.serverTimestamp()});
      return true;
    });
  }

  // ---------- shared question packs ----------

  Future<String> publishPack({
    required String ownerUid,
    required String title,
    required List<QuizQuestion> questions,
  }) async {
    final ref = _db.collection('packs').doc();
    await ref.set({
      'ownerUid': ownerUid,
      'title': title,
      'questions': questions.map((q) => q.toJson()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<List<Map<String, dynamic>>> fetchPacks({int limit = 30}) async {
    final snap = await _db
        .collection('packs')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return [for (final d in snap.docs) {'id': d.id, ...d.data()}];
  }
}
