import 'dart:convert';

import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

class QuestionPack {
  final String id;
  final String? ownerId;
  final String title;
  final String? remoteId;
  final int questionCount;
  const QuestionPack(this.id, this.ownerId, this.title, this.remoteId, this.questionCount);
}

/// Custom question packs created by the player (playable offline).
class QuestionPacksDao {
  final AppDatabase _db;
  QuestionPacksDao(this._db);

  /// Creates a pack, or replaces the title and questions of an existing one,
  /// in a single transaction.
  Future<void> save({
    required String id,
    required String title,
    required List<QuizQuestion> questions,
    String? ownerId,
  }) =>
      _db.db.transaction((txn) async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final updated = await txn.update(
            'question_packs', {'title': title, 'updated_at': now},
            where: 'id = ?', whereArgs: [id]);
        if (updated == 0) {
          await txn.insert('question_packs', {
            'id': id,
            'owner_id': ownerId,
            'title': title,
            'created_at': now,
            'updated_at': now,
          });
        }
        await txn.delete('pack_questions', where: 'pack_id = ?', whereArgs: [id]);
        for (var i = 0; i < questions.length; i++) {
          final q = questions[i];
          await txn.insert('pack_questions', {
            'pack_id': id,
            'position': i,
            'question': q.question,
            'options': jsonEncode(q.options),
            'correct_index': q.correctAnswerIndex,
          });
        }
      });

  Future<List<QuestionPack>> all({String? ownerId}) async {
    final rows = await _db.db.rawQuery('''
      SELECT p.id, p.owner_id, p.title, p.remote_id, COUNT(q.id) AS n
      FROM question_packs p LEFT JOIN pack_questions q ON q.pack_id = p.id
      ${ownerId == null ? '' : 'WHERE p.owner_id = ?'}
      GROUP BY p.id ORDER BY p.updated_at DESC''', [if (ownerId != null) ownerId]);
    return [
      for (final r in rows)
        QuestionPack(r['id'] as String, r['owner_id'] as String?, r['title'] as String,
            r['remote_id'] as String?, r['n'] as int),
    ];
  }

  Future<List<QuizQuestion>> questionsOf(String packId) async {
    final rows = await _db.db.query('pack_questions',
        where: 'pack_id = ?', whereArgs: [packId], orderBy: 'position');
    return [
      for (final r in rows)
        QuizQuestion(
          question: r['question'] as String,
          options: [for (final o in jsonDecode(r['options'] as String) as List) o as String],
          correctAnswerIndex: r['correct_index'] as int,
        ),
    ];
  }

  Future<void> markShared(String packId, String remoteId) => _db.db.update(
      'question_packs', {'remote_id': remoteId},
      where: 'id = ?', whereArgs: [packId]);

  /// Deleting a pack also deletes its questions (ON DELETE CASCADE).
  Future<void> delete(String packId) =>
      _db.db.delete('question_packs', where: 'id = ?', whereArgs: [packId]);
}
