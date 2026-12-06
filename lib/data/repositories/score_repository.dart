import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Saves a finished game for the online leaderboards. The score goes into the
/// SQLite offline queue first and is uploaded when possible.
class ScoreRepository {
  final AuthRepository _auth;
  final SyncTrigger _sync;
  ScoreRepository(this._auth, this._sync);

  Future<void> submit(GameResult r, String playerName) async {
    final uid = _auth.currentUid;
    if (uid == null) return; // local-only account: nothing to upload
    await _sync.queueScore(uid: uid, name: playerName, score: r.score, details: {
      'mode': r.mode,
      'category': r.category,
      'difficulty': r.difficulty,
      'correct': r.correct,
      'total': r.total,
    });
  }
}
