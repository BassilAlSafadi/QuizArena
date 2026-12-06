import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

/// SQLite database. Requirement 2 needs the API cache and the offline queue;
/// the remaining tables of Requirement 3 (players, matches, packs, ...) are
/// added by increasing [version] and extending [_onUpgrade].
class AppDatabase {
  static const int version = 1;
  static const String fileName = 'quiz_arena.db';

  final Database db;
  AppDatabase._(this.db);

  static Future<AppDatabase> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), fileName);
    final db = await openDatabase(
      dbPath,
      version: version,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE api_cache (
            cache_key TEXT PRIMARY KEY,
            body TEXT NOT NULL,
            fetched_at INTEGER NOT NULL
          )''');
        // Queue of changes made offline, uploaded by SyncService.
        await db.execute('''
          CREATE TABLE pending_changes (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )''');
        await db.execute(
            'CREATE INDEX idx_pending_created ON pending_changes(created_at)');
      },
    );
    return AppDatabase._(db);
  }
}
