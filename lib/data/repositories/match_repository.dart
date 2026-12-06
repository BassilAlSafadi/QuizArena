import 'package:uuid/uuid.dart';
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

  MatchRepository(this._matches, this._auth, this._sync, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  /// Stores the game. The match id is generated here, on the device, and is
  /// reused as the Firestore document id: a retried upload counts only once.
  Future<SaveOutcome> saveGame(
    GameResult result,
    String playerName,
    List<MatchAnswer> answers, {
    String? challengeId,
    String? matchId,
  }) async {
    final uid = _auth.currentUid; // null for local accounts and guests
    final match = MatchRecord(
      id: matchId ?? _uuid.v4(),
      playerId: uid ?? MatchesDao.guestId,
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
    if (outcome == SaveOutcome.saved && uid != null) await _sync.requestSync();
    return outcome;
  }

  Future<List<MatchRecord>> history({int limit = 100}) =>
      _matches.history(playerId: _auth.currentUid ?? MatchesDao.guestId, limit: limit);

  Future<List<MatchAnswer>> answers(String matchId) => _matches.answersOf(matchId);

  Future<int?> bestWeeklyScore(DateTime now) =>
      _matches.bestWeeklyScore(_auth.currentUid ?? MatchesDao.guestId, weekId(now));

  Future<Map<String, num>> stats() =>
      _matches.stats(_auth.currentUid ?? MatchesDao.guestId);
}
