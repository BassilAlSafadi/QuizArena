import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';

class PendingScore {
  final String matchId; // also the Firestore document id
  final String playerId;
  final String playerName;
  final int score;
  final Map<String, dynamic> details;
  final DateTime playedAt;
  final int attempts;
  const PendingScore(this.matchId, this.playerId, this.playerName, this.score,
      this.details, this.playedAt, this.attempts);
}

/// Scores waiting for upload to the leaderboards.
class PendingScoresDao {
  static const int maxAttempts = 10;
  final AppDatabase _db;
  PendingScoresDao(this._db);

  /// Used inside the transaction that saves the match. The primary key makes
  /// a second insert of the same match a no-op.
  static Future<void> enqueueIn(
    DatabaseExecutor ex, {
    required String matchId,
    required String playerId,
    required String playerName,
    required int score,
    required Map<String, dynamic> details,
    required DateTime playedAt,
  }) =>
      ex.insert(
        'pending_scores',
        {
          'match_id': matchId,
          'player_id': playerId,
          'player_name': playerName,
          'score': score,
          'details': jsonEncode(details),
          'played_at': playedAt.millisecondsSinceEpoch,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

  /// Oldest first, skipping scores that failed too many times.
  Future<List<PendingScore>> all() async {
    final rows = await _db.db.query('pending_scores',
        where: 'attempts < ?', whereArgs: [maxAttempts], orderBy: 'created_at ASC');
    return [
      for (final r in rows)
        PendingScore(
          r['match_id'] as String,
          r['player_id'] as String,
          r['player_name'] as String,
          r['score'] as int,
          Map<String, dynamic>.from(jsonDecode(r['details'] as String) as Map),
          DateTime.fromMillisecondsSinceEpoch(r['played_at'] as int),
          r['attempts'] as int,
        ),
    ];
  }

  Future<int> count() async => Sqflite.firstIntValue(await _db.db.rawQuery(
          'SELECT COUNT(*) FROM pending_scores WHERE attempts < ?', [maxAttempts])) ??
      0;

  /// After a successful upload: drop the queue row and mark the match synced.
  Future<void> complete(String matchId) => _db.db.transaction((txn) async {
        await txn.delete('pending_scores', where: 'match_id = ?', whereArgs: [matchId]);
        await txn.update('matches', {'synced': 1}, where: 'id = ?', whereArgs: [matchId]);
      });

  Future<void> markFailed(String matchId, String error) => _db.db.rawUpdate(
      'UPDATE pending_scores SET attempts = attempts + 1, last_error = ? WHERE match_id = ?',
      [error, matchId]);
}
