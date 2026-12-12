import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/difficulty_plan.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/remote/question_parser.dart';

void main() {
  group('QuizQuestion model', () {
    test('serializes and deserializes valid JSON', () {
      const question = QuizQuestion(
        question: 'What is 2 + 2?',
        options: ['3', '4', '5', '6'],
        correctAnswerIndex: 1,
        difficultyLevel: 3,
      );

      final decoded = QuizQuestion.fromJson(question.toJson());

      expect(decoded.question, 'What is 2 + 2?');
      expect(decoded.options, ['3', '4', '5', '6']);
      expect(decoded.correctAnswerIndex, 1);
      expect(decoded.difficultyLevel, 3);
    });

    test('rejects missing fields, duplicate options and invalid answers', () {
      expect(
        () => QuizQuestion.fromJson({
          'question': '',
          'options': ['A', 'B', 'C', 'D'],
          'correctIndex': 0,
        }),
        throwsA(isA<ParseException>()),
      );
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['A', 'a', 'C', 'D'],
          'correctIndex': 0,
        }),
        throwsA(isA<ParseException>()),
      );
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['A', 'B', 'C', 'D'],
          'correctIndex': 4,
        }),
        throwsA(isA<ParseException>()),
      );
    });

    test('option reordering keeps the correct answer', () {
      const original = QuizQuestion(
        question: 'Q',
        options: ['A', 'B', 'C', 'D'],
        correctAnswerIndex: 2,
      );

      final reordered = original.withOptionOrder([3, 2, 1, 0]);

      expect(reordered.options, ['D', 'C', 'B', 'A']);
      expect(reordered.options[reordered.correctAnswerIndex], 'C');
    });
  });

  group('API question parsers', () {
    test('decodes Gemini JSON, validates questions and sorts difficulty', () {
      const text = '''
```json
[
  {"question":"Q1","options":["A","B","C","D"],"correctIndex":1,"difficulty":4},
  {"question":"Q2","options":["W","X","Y","Z"],"correctIndex":2,"difficulty":2}
]
```
''';

      final questions = QuestionParser.fromGeminiText(text, 2);

      expect(questions.map((q) => q.question), ['Q2', 'Q1']);
      expect(questions.map((q) => q.difficultyLevel), [2, 4]);
    });

    test('decodes Open Trivia url3986 fields and creates four options', () {
      final questions = QuestionParser.fromOpenTrivia({
        'response_code': 0,
        'results': [
          {
            'question': 'What%20is%201%2B1%3F',
            'correct_answer': '2',
            'incorrect_answers': ['3', '4', '5'],
          }
        ],
      }, 2);

      expect(questions, hasLength(1));
      expect(questions.single.question, 'What is 1+1?');
      expect(questions.single.options, ['3', '4', '5', '2']);
      expect(questions.single.correctAnswerIndex, 3);
      expect(questions.single.difficultyLevel, 2);
    });

    test('rejects malformed API payloads', () {
      expect(
        () => QuestionParser.fromGeminiText('not json', 1),
        throwsA(isA<ParseException>()),
      );
      expect(
        () => QuestionParser.fromOpenTrivia({'results': 'wrong'}, 1),
        throwsA(isA<ParseException>()),
      );
    });

    test('extracts Gemini text and reports blocked responses', () {
      final text = QuestionParser.geminiText({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'first'},
                {'text': 'second'},
              ],
            },
          },
        ],
      });
      expect(text, 'firstsecond');

      expect(
        () => QuestionParser.geminiText({
          'promptFeedback': {'blockReason': 'SAFETY'},
        }),
        throwsA(isA<ParseException>()),
      );
    });
  });

  group('Other data models', () {
    test('TriviaCategory JSON round trip', () {
      const category = TriviaCategory(id: 9, name: 'General Knowledge');

      final decoded = TriviaCategory.fromJson(category.toJson());

      expect(decoded.id, 9);
      expect(decoded.name, 'General Knowledge');
    });

    test('LeaderboardEntry JSON round trip uses default games', () {
      const entry = LeaderboardEntry(name: 'Omar', score: 800, games: 5);
      final decoded = LeaderboardEntry.fromJson(entry.toJson());

      expect(decoded.name, 'Omar');
      expect(decoded.score, 800);
      expect(decoded.games, 5);
      expect(
        LeaderboardEntry.fromJson({'name': 'Sara', 'score': 300}).games,
        1,
      );
    });

    test('GameResult JSON round trip and accuracy', () {
      final date = DateTime(2026, 12, 6, 10, 30);
      final result = GameResult(
        mode: 'Solo',
        category: 'Science',
        difficulty: 'Medium',
        score: 70,
        correct: 7,
        total: 10,
        date: date,
      );

      final decoded = GameResult.fromJson(result.toJson());

      expect(decoded.mode, 'Solo');
      expect(decoded.category, 'Science');
      expect(decoded.difficulty, 'Medium');
      expect(decoded.score, 70);
      expect(decoded.correct, 7);
      expect(decoded.total, 10);
      expect(decoded.date, date);
      expect(decoded.accuracy, 0.7);
      expect(
        GameResult(
          mode: 'Solo',
          category: 'Science',
          difficulty: 'Easy',
          score: 0,
          correct: 0,
          total: 0,
          date: DateTime(2026),
        ).accuracy,
        0,
      );
    });

    test('MatchAnswer database row round trip preserves null answers', () {
      const answer = MatchAnswer(
        question: 'Q1',
        chosenAnswer: null,
        correctAnswer: 'Paris',
        isCorrect: false,
        timeTakenMs: 10000,
      );

      final decoded = MatchAnswer.fromRow(answer.toRow('m1', 0));

      expect(decoded.question, 'Q1');
      expect(decoded.chosenAnswer, isNull);
      expect(decoded.correctAnswer, 'Paris');
      expect(decoded.isCorrect, isFalse);
      expect(decoded.timeTakenMs, 10000);
    });

    test('MatchRecord database row round trip', () {
      final record = MatchRecord(
        id: 'm1',
        playerId: 'p1',
        playerName: 'Omar',
        mode: 'Pass & Play',
        category: 'History',
        difficulty: 'Hard',
        score: 90,
        correct: 9,
        total: 10,
        weekId: '2026-W49',
        challengeId: 'challenge-1',
        playedAt: DateTime(2026, 12, 6),
        synced: true,
      );

      final decoded = MatchRecord.fromRow(record.toRow());

      expect(decoded.id, 'm1');
      expect(decoded.playerId, 'p1');
      expect(decoded.challengeId, 'challenge-1');
      expect(decoded.synced, isTrue);
      expect(decoded.playedAt, record.playedAt);
      expect(decoded.accuracy, 0.9);
    });

    test('QuizSet preserves questions and source', () {
      const question = QuizQuestion(
        question: 'Q',
        options: ['A', 'B', 'C', 'D'],
        correctAnswerIndex: 0,
      );
      const set = QuizSet([question], QuestionSource.cache);

      expect(set.source, QuestionSource.cache);
      expect(set.questions, hasLength(1));
      expect(set.questions.single, same(question));
    });

    test('DifficultyPlan maps levels and trivia buckets', () {
      expect(DifficultyPlan.levels(difficulty: 'Easy', count: 3), [1, 2, 3]);
      expect(DifficultyPlan.triviaBucket(1), 'easy');
      expect(DifficultyPlan.triviaBucket(3), 'medium');
      expect(DifficultyPlan.triviaBucket(5), 'hard');
    });
  });
}
