import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';

/// Friend challenges and shared question packs (Firestore).
class ChallengeRepository {
  final FirestoreDataSource? Function() _remote;
  final AuthRepository _auth;

  /// Keeps a finished attempt for upload when the direct write fails.
  final Future<void> Function(Map<String, dynamic> attempt)? _queueAttempt;

  ChallengeRepository(this._remote, this._auth, {
    Future<void> Function(Map<String, dynamic> attempt)? queueAttempt,
  }) : _queueAttempt = queueAttempt;

  bool get isAvailable =>
      FirebaseBootstrap.ready && _auth.currentUid != null;

  FirestoreDataSource get _ds {
    final r = FirebaseBootstrap.ready ? _remote() : null;
    if (r == null || _auth.currentUid == null) {
      throw const AuthFailure('Sign in with an online account to use challenges.');
    }
    return r;
  }

  /// The friend with this nickname. Throws when there is none.
  Future<({String uid, String nickname})> findFriend(String nickname) async {
    final friend = await _ds.findPlayerByNickname(nickname);
    if (friend == null) {
      throw BadRequestException('No player is called "${nickname.trim()}".');
    }
    if (friend.uid == _auth.currentUid) {
      throw const BadRequestException('You cannot challenge yourself.');
    }
    return friend;
  }

  Future<String> createChallenge({
    required String creatorName,
    required String category,
    required String difficulty,
    required List<QuizQuestion> questions,
    required String toUid,
    required String toName,
    required int creatorScore,
  }) =>
      _ds.createChallenge(
        creatorUid: _auth.currentUid!,
        creatorName: creatorName,
        category: category,
        difficulty: difficulty,
        questions: questions,
        toUid: toUid,
        toName: toName,
        creatorScore: creatorScore,
      );

  /// Challenges sent by, or sent to, the signed-in player with their results.
  Future<List<Challenge>> challenges({required bool sent}) async {
    final ds = _ds;
    final me = _auth.currentUid!;
    final docs = await ds.fetchChallenges(me, sent: sent);
    return Future.wait([
      for (final data in docs)
        () async {
          final opponent = sent ? data['toUid'] as String? : me;
          return Challenge.fromMap(
            data,
            sent: sent,
            createdAt: data['createdAtDate'] as DateTime?,
            opponentScore: opponent == null
                ? null
                : await ds.fetchAttemptScore(data['id'] as String, opponent),
          );
        }(),
    ]);
  }

  /// The exact question set stored with the challenge.
  Future<List<QuizQuestion>> loadChallengeQuestions(String id) async {
    final data = await _ds.fetchChallenge(id);
    if (data == null) throw const BadRequestException('Challenge not found.');
    return [
      for (final q in data['questions'] as List)
        QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ];
  }

  /// False when the player already completed this challenge (first attempt
  /// counts). When the upload fails it is queued and retried by the SyncService.
  Future<bool> submitAttempt({
    required String challengeId,
    required String name,
    required int score,
  }) async {
    final uid = _auth.currentUid!;
    try {
      return await _ds.submitChallengeAttempt(
          challengeId: challengeId, uid: uid, name: name, score: score);
    } on AppException {
      rethrow;
    } catch (_) {
      final queue = _queueAttempt;
      if (queue == null) rethrow;
      await queue({
        'challengeId': challengeId,
        'uid': uid,
        'name': name,
        'score': score,
      });
      return true;
    }
  }

  Future<String> publishPack(String title, List<QuizQuestion> questions) =>
      _ds.publishPack(ownerUid: _auth.currentUid!, title: title, questions: questions);

  Future<List<Map<String, dynamic>>> sharedPacks() => _ds.fetchPacks();
}
