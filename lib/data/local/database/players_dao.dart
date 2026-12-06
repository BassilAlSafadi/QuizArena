import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';

/// Local copy of the player profiles.
class PlayersDao {
  final AppDatabase _db;
  PlayersDao(this._db);

  /// Creates the player if missing, otherwise refreshes the nickname.
  Future<void> upsert(String id, String nickname,
      {String? email, bool isGuest = false}) {
    return _upsert(_db.db, id, nickname, email: email, isGuest: isGuest);
  }

  /// Same as [upsert] but inside a running transaction.
  static Future<void> upsertIn(DatabaseExecutor ex, String id, String nickname,
          {String? email, bool isGuest = false}) =>
      _upsert(ex, id, nickname, email: email, isGuest: isGuest);

  static Future<void> _upsert(DatabaseExecutor ex, String id, String nickname,
      {String? email, bool isGuest = false}) async {
    final updated = await ex.update(
      'players',
      {'nickname': nickname, if (email != null) 'email': email},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updated == 0) {
      await ex.insert('players', {
        'id': id,
        'nickname': nickname,
        'email': email,
        'is_guest': isGuest ? 1 : 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<String?> nicknameOf(String id) async {
    final rows = await _db.db
        .query('players', columns: ['nickname'], where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first['nickname'] as String;
  }

  /// For the "nickname must be unique" rule. [exceptId] lets a player keep
  /// their own name when editing the profile.
  Future<bool> isNicknameTaken(String nickname, {String? exceptId}) async {
    final rows = await _db.db.query(
      'players',
      columns: ['id'],
      where: 'nickname = ? COLLATE NOCASE AND id != ?',
      whereArgs: [nickname, exceptId ?? ''],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
