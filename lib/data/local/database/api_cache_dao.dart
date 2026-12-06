import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';

/// Stores API responses so previously loaded data works offline.
class ApiCacheDao {
  final AppDatabase _db;
  ApiCacheDao(this._db);

  Future<void> put(String key, String body) => _db.db.insert(
        'api_cache',
        {
          'cache_key': key,
          'body': body,
          'fetched_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<String?> get(String key) async {
    final rows = await _db.db
        .query('api_cache', where: 'cache_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['body'] as String;
  }

  /// Newest cached body whose key starts with [prefix].
  Future<String?> latestWithPrefix(String prefix) async {
    final rows = await _db.db.query('api_cache',
        where: 'cache_key LIKE ?',
        whereArgs: ['$prefix%'],
        orderBy: 'fetched_at DESC',
        limit: 1);
    return rows.isEmpty ? null : rows.first['body'] as String;
  }
}
