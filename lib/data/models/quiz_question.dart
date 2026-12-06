import 'package:quiz_arena/core/errors/app_exceptions.dart';

/// A multiple-choice question: always exactly 4 options, one correct.
class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctAnswerIndex;

  /// 1 (very easy) ... 5 (expert). Rises through a quiz.
  final int difficultyLevel;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
    this.difficultyLevel = 1,
  });

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'correctIndex': correctAnswerIndex,
        'difficulty': difficultyLevel,
      };

  /// Strict parser/validator: throws [ParseException] when the data breaks
  /// the question rules (4 distinct non-empty options, one valid correct index).
  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    final q = (j['question'] ?? '').toString().trim();
    final rawOptions = j['options'];
    final idx = j['correctIndex'];
    if (q.isEmpty || rawOptions is! List || idx is! int) {
      throw const ParseException('A question is missing required fields.');
    }
    final options = rawOptions.map((o) => o.toString().trim()).toList();
    if (options.length != 4 ||
        options.any((o) => o.isEmpty) ||
        options.map((o) => o.toLowerCase()).toSet().length != 4) {
      throw const ParseException('A question does not have 4 distinct options.');
    }
    if (idx < 0 || idx > 3) {
      throw const ParseException('A question has an invalid correct answer.');
    }
    final d = j['difficulty'];
    return QuizQuestion(
      question: q,
      options: options,
      correctAnswerIndex: idx,
      difficultyLevel: d is int ? d.clamp(1, 5) : 1,
    );
  }

  /// Same question with the options in a new order (correct index follows).
  QuizQuestion withOptionOrder(List<int> order) => QuizQuestion(
        question: question,
        options: [for (final i in order) options[i]],
        correctAnswerIndex: order.indexOf(correctAnswerIndex),
        difficultyLevel: difficultyLevel,
      );
}
