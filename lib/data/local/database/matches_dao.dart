import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/local/database/players_dao.dart';
import 'package:quiz_arena/data/models/match_record.dart';

/// Match history: `matches` + `match_answers` (+ `pending_scores` for upload).
class MatchesDao {
  final AppDatabase _db;
  MatchesDao(this._db);

  /// Saves a finished game, its answers and (when [uploadAs] is given) its
  /// upload-queue row in ONE transaction, so they either all exist or none.
  ///
  /// Conflict handling happens here:
  ///  - same match id twice            -> [SaveOutcome.duplicate], nothing added
  ///  - challenge already played       -> [SaveOutcome.challengeAlreadyPlayed]
  ///    (unique index on challenge_id + player_id keeps the FIRST attempt)
  Future<SaveOutcome> save(
    MatchRecord match,
    List<MatchAnswer> answers, {
    String? uploadAs,
    Map<String, dynamic> details = const {},
  }) =>
      _db.db.transaction((txn) async {
        if (match.playerId != null) {
          await PlayersDao.upsertIn(txn, match.playerId!, match.playerName,
              isGuest: match.playerId == guestId);
        }
        final inserted = await txn.insert('matches', match.toRow(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
        if (inserted == 0) {
          final same = await txn.query('matches',
              columns: ['id'], where: 'id = ?', whereArgs: [match.id], limit: 1);
          return same.isNotEmpty
              ? SaveOutcome.duplicate
              : SaveOutcome.challengeAlreadyPlayed;
        }
        for (var i = 0; i < answers.length; i++) {
          await txn.insert('match_answers', answers[i].toRow(match.id, i));
        }
        if (uploadAs != null) {
          await PendingScoresDao.enqueueIn(
            txn,
            matchId: match.id,
            playerId: uploadAs,
            playerName: match.playerName,
            score: match.score,
            details: details,
            playedAt: match.playedAt,
          );
        }
        return SaveOutcome.saved;
      });

  /// Player id used for games played without an account.
  static const guestId = 'guest';

  /// Newest first. [playerId] null = every match on the device.
  Future<List<MatchRecord>> history({String? playerId, int limit = 100}) async {
    final rows = await _db.db.query('matches',
        where: playerId == null ? null : 'player_id = ?',
        whereArgs: playerId == null ? null : [playerId],
        orderBy: 'played_at DESC',
        limit: limit);
    return rows.map(MatchRecord.fromRow).toList();
  }

  Future<List<MatchAnswer>> answersOf(String matchId) async {
    final rows = await _db.db.query('match_answers',
        where: 'match_id = ?', whereArgs: [matchId], orderBy: 'position');
    return rows.map(MatchAnswer.fromRow).toList();
  }

  /// Best score of a player in one ISO week (null = no game that week).
  /// This is the value that must be kept on the weekly leaderboard.
  Future<int?> bestWeeklyScore(String playerId, String weekId) async =>
      Sqflite.firstIntValue(await _db.db.rawQuery(
          'SELECT MAX(score) FROM matches WHERE player_id = ? AND week_id = ?',
          [playerId, weekId]));

  /// Games played, total score and accuracy for the profile charts.
  Future<Map<String, num>> stats(String playerId) async {
    final r = (await _db.db.rawQuery('''
      SELECT COUNT(*) AS games, COALESCE(SUM(score), 0) AS score,
             COALESCE(SUM(correct), 0) AS correct, COALESCE(SUM(total), 0) AS total
      FROM matches WHERE player_id = ?''', [playerId])).first;
    final total = r['total'] as int;
    return {
      'games': r['games'] as int,
      'score': r['score'] as int,
      'accuracy': total == 0 ? 0.0 : (r['correct'] as int) / total,
    };
  }
}
