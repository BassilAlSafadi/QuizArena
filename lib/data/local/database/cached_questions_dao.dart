import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

/// Questions stored for offline play.
///
/// Rotation rule: a question is not served again until every cached question
/// of its category has been served. `used = 1` marks the questions already
/// played in the current cycle; when a category runs out, a new cycle starts.
class CachedQuestionsDao {
  final AppDatabase _db;
  final CategoriesDao _categories;
  CachedQuestionsDao(this._db, this._categories);

  /// Adds questions to the cache; a question already stored is left alone.
  Future<void> addAll(String category, List<QuizQuestion> questions, {int? triviaId}) =>
      _db.db.transaction((txn) async {
        final categoryId = await _categories.ensure(category, triviaId: triviaId, executor: txn);
        final now = DateTime.now().millisecondsSinceEpoch;
        for (final q in questions) {
          await txn.insert(
            'cached_questions',
            {
              'category_id': categoryId,
              'question': q.question,
              'options': jsonEncode(q.options),
              'correct_index': q.correctAnswerIndex,
              'difficulty': q.difficultyLevel,
              'cached_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      });

  Future<int> count(String category) async =>
      Sqflite.firstIntValue(await _db.db.rawQuery('''
        SELECT COUNT(*) FROM cached_questions q
        JOIN categories c ON c.id = q.category_id WHERE c.name = ?''', [category])) ??
      0;

  /// Next [count] questions of [category] for offline play, easiest first.
  /// Returns fewer when the cache holds fewer questions than asked.
  Future<List<QuizQuestion>> nextBatch(String category, int count) =>
      _db.db.transaction((txn) async {
        final cat = await txn.query('categories',
            columns: ['id'], where: 'name = ?', whereArgs: [category], limit: 1);
        if (cat.isEmpty) return <QuizQuestion>[];
        final categoryId = cat.first['id'] as int;

        // query() returns a read-only list, so copy it before adding to it.
        final chosen = [
          ...await txn.query('cached_questions',
              where: 'category_id = ? AND used = 0',
              whereArgs: [categoryId],
              orderBy: 'RANDOM()',
              limit: count),
        ];

        if (chosen.length < count) {
          // Every question has been played: start a new cycle. The questions
          // picked above stay marked as used, so they are not repeated now.
          final keep = chosen.map((r) => r['id']).toList();
          await txn.update('cached_questions', {'used': 0},
              where: 'category_id = ?${keep.isEmpty ? '' : ' AND id NOT IN (${List.filled(keep.length, '?').join(',')})'}',
              whereArgs: [categoryId, ...keep]);
          chosen.addAll(await txn.query('cached_questions',
              where:
                  'category_id = ? AND used = 0${keep.isEmpty ? '' : ' AND id NOT IN (${List.filled(keep.length, '?').join(',')})'}',
              whereArgs: [categoryId, ...keep],
              orderBy: 'RANDOM()',
              limit: count - chosen.length));
        }

        final ids = chosen.map((r) => r['id']).toList();
        if (ids.isNotEmpty) {
          await txn.rawUpdate(
              'UPDATE cached_questions SET used = 1 WHERE id IN (${List.filled(ids.length, '?').join(',')})',
              ids);
        }
        final list = [
          for (final r in chosen)
            QuizQuestion(
              question: r['question'] as String,
              options: [for (final o in jsonDecode(r['options'] as String) as List) o as String],
              correctAnswerIndex: r['correct_index'] as int,
              difficultyLevel: r['difficulty'] as int,
            ),
        ]..sort((a, b) => a.difficultyLevel.compareTo(b.difficultyLevel));
        return list;
      });
}
