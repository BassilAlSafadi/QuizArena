import 'package:uuid/uuid.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';

/// A pack another player shared.
class SharedPack {
  final String id;
  final String title;
  final List<QuizQuestion> questions;
  const SharedPack(this.id, this.title, this.questions);
}

/// Custom question packs: stored in SQLite, shared through Firestore.
class PackRepository {
  final QuestionPacksDao _packs;
  final ChallengeRepository _online;
  final Uuid _uuid = const Uuid();

  PackRepository(this._packs, this._online);

  Future<List<QuestionPack>> myPacks() => _packs.all();

  Future<List<QuizQuestion>> questionsOf(String id) => _packs.questionsOf(id);

  /// Creates a pack ([id] null) or replaces an existing one.
  Future<String> save({
    String? id,
    required String title,
    required List<QuizQuestion> questions,
  }) async {
    final error = packError(title, questions);
    if (error != null) throw BadRequestException(error);
    final packId = id ?? _uuid.v4();
    await _packs.save(id: packId, title: title.trim(), questions: questions);
    return packId;
  }

  /// Why a pack cannot be saved, or null.
  static String? packError(String title, List<QuizQuestion> questions) {
    if (title.trim().isEmpty) return 'Give the pack a title';
    if (questions.isEmpty) return 'Add at least one question';
    for (final q in questions) {
      final error = customQuestionError(
        question: q.question,
        options: q.options,
        correctIndex: q.correctAnswerIndex,
      );
      if (error != null) return error;
    }
    return null;
  }

  Future<void> delete(String id) => _packs.delete(id);

  Future<void> share(QuestionPack pack) async {
    final remoteId = await _online.publishPack(
        pack.title, await _packs.questionsOf(pack.id));
    await _packs.markShared(pack.id, remoteId);
  }

  Future<List<SharedPack>> sharedPacks() async => [
    for (final data in await _online.sharedPacks())
      SharedPack(
        data['id'] as String,
        (data['title'] ?? 'Untitled').toString(),
        [
          for (final q in (data['questions'] as List? ?? const []))
            QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
        ],
      ),
  ];

  /// Copies a shared pack to this device so it can be played offline.
  Future<String> import(SharedPack pack) =>
      save(title: pack.title, questions: pack.questions);
}
