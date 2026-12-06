import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/utils/week_id.dart';
import 'package:quiz_arena/data/models/difficulty_plan.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/remote/question_parser.dart';
import 'package:quiz_arena/data/remote/quiz_prompt.dart';

String q(int n, int d, {int correct = 0, List<String>? options}) =>
    '{"question":"Q$n","options":${options ?? ['"a$n"', '"b$n"', '"c$n"', '"d$n"']},"correctIndex":$correct,"difficulty":$d}';

void main() {
  group('DifficultyPlan', () {
    test('never decreases and stays inside the range for every setting', () {
      for (final d in ['Easy', 'Medium', 'Hard']) {
        for (final n in [1, 2, 5, 10, 30]) {
          final l = DifficultyPlan.levels(difficulty: d, count: n);
          expect(l, hasLength(n));
          for (var i = 1; i < l.length; i++) {
            expect(l[i], greaterThanOrEqualTo(l[i - 1]));
          }
        }
      }
      expect(DifficultyPlan.levels(difficulty: 'Easy', count: 5), [1, 2, 2, 3, 3]);
      expect(DifficultyPlan.levels(difficulty: 'Hard', count: 3), [3, 4, 5]);
    });
  });

  group('QuizPrompt', () {
    test('states 4 options, one correct answer and rising difficulty', () {
      final p = QuizPrompt.build(category: 'History', levels: [1, 3, 5]);
      expect(p, contains('EXACTLY 4 answer options'));
      expect(p, contains('INCREASES'));
      expect(p, contains('Question 3: difficulty 5 (expert)'));
      expect(p, contains('"History"'));
    });
  });

  group('QuestionParser', () {
    test('parses, strips code fences, and sorts by difficulty', () {
      final text = '```json\n[${q(2, 3)},${q(1, 1)}]\n```';
      final r = QuestionParser.fromGeminiText(text, 2);
      expect(r.map((e) => e.question), ['Q1', 'Q2']);
    });

    test('rejects questions without exactly 4 distinct options', () {
      expect(() => QuestionParser.fromGeminiText('[${q(1, 1, options: ['"a"', '"b"', '"c"'])}]', 1),
          throwsA(isA<ParseException>()));
      expect(() => QuestionParser.fromGeminiText('[${q(1, 1, options: ['"a"', '"A"', '"c"', '"d"'])}]', 1),
          throwsA(isA<ParseException>()));
    });

    test('rejects bad correct index, bad JSON and too few questions', () {
      expect(() => QuestionParser.fromGeminiText('[${q(1, 1, correct: 4)}]', 1), throwsA(isA<ParseException>()));
      expect(() => QuestionParser.fromGeminiText('not json', 1), throwsA(isA<ParseException>()));
      expect(() => QuestionParser.fromGeminiText('[${q(1, 1)}]', 2), throwsA(isA<ParseException>()));
    });

    test('geminiText reports a blocked prompt', () {
      expect(() => QuestionParser.geminiText({'promptFeedback': {'blockReason': 'SAFETY'}}),
          throwsA(isA<ParseException>()));
    });
  });

  test('withOptionOrder keeps the correct answer', () {
    const original = QuizQuestion(question: 'q', options: ['a', 'b', 'c', 'd'], correctAnswerIndex: 2);
    final shuffled = original.withOptionOrder([3, 2, 1, 0]);
    expect(shuffled.options[shuffled.correctAnswerIndex], 'c');
  });

  test('weekId follows ISO-8601', () {
    expect(weekId(DateTime(2026, 1, 1)), '2026-W01');
    expect(weekId(DateTime(2026, 12, 6)), '2026-W49');
    expect(weekId(DateTime(2027, 1, 1)), '2026-W53');
  });
}
