import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';

/// Quiz categories kept locally so the category list works offline and so
/// cached questions can point to a category row.
class CategoriesDao {
  final AppDatabase _db;
  CategoriesDao(this._db);

  /// Stores the list (new names are added, known names get their trivia id).
  Future<void> saveAll(List<TriviaCategory> categories) =>
      _db.db.transaction((txn) async {
        for (final c in categories) {
          await ensure(c.name, triviaId: c.id, executor: txn);
        }
      });

  Future<List<TriviaCategory>> all() async {
    final rows = await _db.db.query('categories', orderBy: 'name COLLATE NOCASE');
    return [
      for (final r in rows)
        TriviaCategory(id: r['trivia_id'] as int?, name: r['name'] as String),
    ];
  }

  /// Returns the id of the category with this name, creating it if needed.
  Future<int> ensure(String name, {int? triviaId, DatabaseExecutor? executor}) async {
    final ex = executor ?? _db.db;
    await ex.insert('categories', {'name': name, 'trivia_id': triviaId},
        conflictAlgorithm: ConflictAlgorithm.ignore);
    if (triviaId != null) {
      await ex.update('categories', {'trivia_id': triviaId},
          where: 'name = ? AND trivia_id IS NULL', whereArgs: [name]);
    }
    final rows = await ex.query('categories',
        columns: ['id'], where: 'name = ?', whereArgs: [name], limit: 1);
    return rows.first['id'] as int;
  }
}
