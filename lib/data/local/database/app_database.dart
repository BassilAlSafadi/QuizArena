import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/db_key_provider.dart';

/// Encrypted SQLite database (SQLCipher).
///
/// Version 1 (Requirement 2): api_cache, pending_changes.
/// Version 2 (Requirement 3): players, categories, cached_questions,
/// question_packs, pack_questions, matches, match_answers, pending_scores.
///
/// Relationships
///   players 1─* matches 1─* match_answers
///   matches 1─0..1 pending_scores            (same match_id)
///   players 1─* question_packs 1─* pack_questions
///   categories 1─* cached_questions
class AppDatabase {
  static const int version = 2;
  static const String fileName = 'quiz_arena.db';

  final Database db;
  AppDatabase._(this.db);

  /// Opens the database.
  ///  - app: leave [password] and [factory] empty; the key comes from
  ///    [DbKeyProvider] and the file is encrypted with SQLCipher;
  ///  - tests: pass a [factory] (sqflite_common_ffi) and an in-memory [path];
  ///    SQLCipher needs the Android/iOS plugin, so tests run without it.
  static Future<AppDatabase> open({
    String? path,
    String? password,
    DatabaseFactory? factory,
  }) async {
    if (factory != null) {
      final db = await factory.openDatabase(
        path ?? inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: version,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
      return AppDatabase._(db);
    }

    final dbPath = path ?? p.join(await getDatabasesPath(), fileName);
    final key = password ?? await DbKeyProvider().getKey();
    Future<Database> openWithKey() => openDatabase(
          dbPath,
          version: version,
          password: key,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        );
    try {
      return AppDatabase._(await openWithKey());
    } on DatabaseException catch (e) {
      // A file made before encryption existed (or with a lost key) cannot be
      // read. It only held a cache and a development queue, so start fresh.
      if (!e.toString().contains('file is not a database')) rethrow;
      await deleteDatabase(dbPath);
      final journal = File('$dbPath-journal');
      if (await journal.exists()) await journal.delete();
      return AppDatabase._(await openWithKey());
    }
  }

  Future<void> close() => db.close();

  // ---------- schema ----------

  static Future<void> _onConfigure(Database db) =>
      db.execute('PRAGMA foreign_keys = ON'); // enforce the relationships

  static Future<void> _onCreate(Database db, int v) async {
    await _createV1(db);
    await _createV2(db);
  }

  static Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    if (oldV < 2) await _createV2(db);
  }

  static Future<void> _createV1(Database db) async {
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
  }

  static Future<void> _createV2(Database db) async {
    await db.execute('''
      CREATE TABLE players (
        id TEXT PRIMARY KEY,                 -- Firebase uid, or a local id
        nickname TEXT NOT NULL,
        email TEXT,
        is_guest INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');
    await db.execute(
        'CREATE INDEX idx_players_nickname ON players(nickname COLLATE NOCASE)');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trivia_id INTEGER,                   -- Open Trivia DB id, if any
        name TEXT NOT NULL UNIQUE
      )''');

    // Questions kept for offline play. `used` marks the questions already
    // played in the current cycle of their category (see CachedQuestionsDao).
    await db.execute('''
      CREATE TABLE cached_questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL
          REFERENCES categories(id) ON DELETE CASCADE,
        question TEXT NOT NULL,
        options TEXT NOT NULL,               -- JSON list of 4 strings
        correct_index INTEGER NOT NULL CHECK (correct_index BETWEEN 0 AND 3),
        difficulty INTEGER NOT NULL DEFAULT 1,
        used INTEGER NOT NULL DEFAULT 0,
        cached_at INTEGER NOT NULL,
        UNIQUE (category_id, question)
      )''');
    await db.execute(
        'CREATE INDEX idx_cached_cat_used ON cached_questions(category_id, used)');

    await db.execute('''
      CREATE TABLE question_packs (
        id TEXT PRIMARY KEY,                 -- device-generated UUID
        owner_id TEXT REFERENCES players(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        remote_id TEXT,                      -- Firestore id once shared
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )''');
    await db.execute('CREATE INDEX idx_packs_owner ON question_packs(owner_id)');

    await db.execute('''
      CREATE TABLE pack_questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pack_id TEXT NOT NULL REFERENCES question_packs(id) ON DELETE CASCADE,
        position INTEGER NOT NULL,
        question TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL CHECK (correct_index BETWEEN 0 AND 3),
        UNIQUE (pack_id, position)
      )''');

    // One row per player per finished game.
    await db.execute('''
      CREATE TABLE matches (
        id TEXT PRIMARY KEY,                 -- device-generated UUID
        player_id TEXT REFERENCES players(id) ON DELETE SET NULL,
        player_name TEXT NOT NULL,
        mode TEXT NOT NULL,
        category TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        score INTEGER NOT NULL,
        correct INTEGER NOT NULL,
        total INTEGER NOT NULL,
        week_id TEXT NOT NULL,               -- ISO week, e.g. 2026-W49
        challenge_id TEXT,                   -- set for friend challenges
        played_at INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute(
        'CREATE INDEX idx_matches_player_date ON matches(player_id, played_at DESC)');
    await db.execute(
        'CREATE INDEX idx_matches_week ON matches(player_id, week_id, score DESC)');
    // Conflict rule: only the first completed attempt of a challenge counts.
    await db.execute('''
      CREATE UNIQUE INDEX uq_matches_challenge_attempt
        ON matches(challenge_id, player_id) WHERE challenge_id IS NOT NULL''');

    await db.execute('''
      CREATE TABLE match_answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        position INTEGER NOT NULL,
        question TEXT NOT NULL,
        chosen_answer TEXT,                  -- null = skipped or timed out
        correct_answer TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        time_taken_ms INTEGER NOT NULL,
        UNIQUE (match_id, position)
      )''');

    // Scores waiting for upload. match_id is both the primary key and the
    // Firestore document id, so a retried upload can never count twice.
    await db.execute('''
      CREATE TABLE pending_scores (
        match_id TEXT PRIMARY KEY REFERENCES matches(id) ON DELETE CASCADE,
        player_id TEXT NOT NULL,
        player_name TEXT NOT NULL,
        score INTEGER NOT NULL,
        details TEXT NOT NULL,
        played_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )''');
    await db.execute(
        'CREATE INDEX idx_pending_scores_created ON pending_scores(created_at)');
  }
}
