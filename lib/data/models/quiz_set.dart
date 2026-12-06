import 'package:quiz_arena/data/models/quiz_question.dart';

enum QuestionSource { gemini, openTrivia, cache }

/// A loaded quiz and where it came from.
class QuizSet {
  final List<QuizQuestion> questions;
  final QuestionSource source;
  const QuizSet(this.questions, this.source);
}
