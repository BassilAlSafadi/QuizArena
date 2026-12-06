import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';

/// Loads the questions of a quiz (Gemini -> Open Trivia DB -> cache).
class QuizLoaderViewModel extends ChangeNotifier {
  final QuestionRepository _repository;
  QuizLoaderViewModel(this._repository);

  bool isLoading = false;
  String? error;

  Future<QuizSet?> load({
    required String category,
    required String difficulty,
    required int count,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      return await _repository.getQuestions(
          category: category, difficulty: difficulty, count: count);
    } on AppException catch (e) {
      error = e.message;
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
