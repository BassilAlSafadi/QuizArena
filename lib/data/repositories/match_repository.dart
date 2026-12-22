import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:quiz_arena/core/game/day_streak.dart';
import 'package:quiz_arena/core/utils/week_id.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Saves finished games in SQLite (history + answers + upload queue) and reads
/// the history back. Uploading is done later by the SyncService.
class MatchRepository {
  final MatchesDao _matches;
  final AuthRepository _auth;
  final SyncTrigger _sync;
  final Uuid _uuid;

  /// Bumped after every saved game so open screens can reload.
  final ValueNotifier<int> changes = ValueNotifier(0);

  MatchRepository(this._matches, this._auth, this._sync, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  /// Stores the game. The match id is generated here, on the device, and is
  /// reused as the Firestore document id: a retried upload counts only once.
  ///
  /// [localPlayer] marks a Pass & Play participant: the game stays on the
  /// device and is not credited to the signed-in account.
  Future<SaveOutcome> saveGame(
    GameResult result,
    String playerName,
    List<MatchAnswer> answers, {
    String? challengeId,
    String? matchId,
    bool localPlayer = false,
  }) async {
    // null for local accounts, guests and Pass & Play participants
    final uid = localPlayer ? null : _auth.currentUid;
    final match = MatchRecord(
      id: matchId ?? _uuid.v4(),
      playerId: localPlayer
          ? '${MatchesDao.passPrefix}${playerName.toLowerCase()}'
          : uid ?? MatchesDao.guestId,
      playerName: playerName,
      mode: result.mode,
      category: result.category,
      difficulty: result.difficulty,
      score: result.score,
      correct: result.correct,
      total: result.total,
      weekId: weekId(result.date),
      challengeId: challengeId,
      playedAt: result.date,
    );
    final outcome = await _matches.save(
      match,
      answers,
      uploadAs: uid,
      details: {
        'mode': result.mode,
        'category': result.category,
        'difficulty': result.difficulty,
        'correct': result.correct,
        'total': result.total,
      },
    );
    if (outcome == SaveOutcome.saved) {
      changes.value++;
      if (uid != null) await _sync.requestSync();
    }
    return outcome;
  }

  String get _me => _auth.currentUid ?? MatchesDao.guestId;

  Future<List<MatchRecord>> history({int limit = 100}) => _matches.history(
      playerId: _me, limit: limit, includePassAndPlay: true);

  /// Consecutive days with at least one game.
  Future<int> streak(DateTime now) async =>
      currentStreak(await _matches.playDates(_me), now);

  /// The daily challenge can be completed once per calendar day.
  Future<bool> playedDailyChallenge(DateTime now) async {
    final recent = await history(limit: 50);
    return recent.any((m) =>
        m.mode == 'Daily Challenge' &&
        m.playedAt.year == now.year &&
        m.playedAt.month == now.month &&
        m.playedAt.day == now.day);
  }

  Future<List<MatchAnswer>> answers(String matchId) => _matches.answersOf(matchId);

  Future<int?> bestWeeklyScore(DateTime now) =>
      _matches.bestWeeklyScore(_me, weekId(now));

  Future<Map<String, num>> stats() => _matches.stats(_me);
}
