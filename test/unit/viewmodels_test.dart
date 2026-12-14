import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/viewmodels/match_history_view_model.dart';
import 'package:quiz_arena/viewmodels/quiz_loader_view_model.dart';

class FakeQuestionRepository implements QuestionRepository {
  Future<QuizSet> Function({
    required String category,
    required String difficulty,
    required int count,
  })?
  onGetQuestions;

  String? requestedCategory;
  String? requestedDifficulty;
  int? requestedCount;

  @override
  Future<QuizSet> getQuestions({
    required String category,
    required String difficulty,
    required int count,
  }) {
    requestedCategory = category;
    requestedDifficulty = difficulty;
    requestedCount = count;
    return onGetQuestions!(
      category: category,
      difficulty: difficulty,
      count: count,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeMatchRepository implements MatchRepository {
  Future<List<MatchRecord>> Function()? onHistory;
  Future<Map<String, num>> Function()? onStats;
  Future<List<MatchAnswer>> Function(String matchId)? onAnswers;

  @override
  Future<List<MatchRecord>> history({int limit = 100}) => onHistory!();

  @override
  Future<Map<String, num>> stats() => onStats!();

  @override
  Future<List<MatchAnswer>> answers(String matchId) => onAnswers!(matchId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const question = QuizQuestion(
  question: 'What is 2 + 2?',
  options: ['3', '4', '5', '6'],
  correctAnswerIndex: 1,
);

final match = MatchRecord(
  id: 'match-1',
  playerId: 'player-1',
  playerName: 'Nora',
  mode: 'Solo',
  category: 'Science',
  difficulty: 'Easy',
  score: 100,
  correct: 8,
  total: 10,
  weekId: '2026-W50',
  playedAt: DateTime(2026, 12, 13),
);

const matchAnswer = MatchAnswer(
  question: 'What is 2 + 2?',
  chosenAnswer: '4',
  correctAnswer: '4',
  isCorrect: true,
  timeTakenMs: 1200,
);

void main() {
  group('QuizLoaderViewModel', () {
    test(
      'passes requested settings to repository and publishes loaded quiz',
      () async {
        final completion = Completer<QuizSet>();
        final repository = FakeQuestionRepository()
          ..onGetQuestions =
              ({
                required String category,
                required String difficulty,
                required int count,
              }) => completion.future;
        final viewModel = QuizLoaderViewModel(repository);
        var notifications = 0;
        viewModel.addListener(() => notifications++);

        final result = viewModel.load(
          category: 'Science',
          difficulty: 'Hard',
          count: 5,
        );

        expect(viewModel.isLoading, isTrue);
        expect(viewModel.error, isNull);
        expect(repository.requestedCategory, 'Science');
        expect(repository.requestedDifficulty, 'Hard');
        expect(repository.requestedCount, 5);

        completion.complete(const QuizSet([question], QuestionSource.gemini));
        final loaded = await result;

        expect(loaded?.source, QuestionSource.gemini);
        expect(loaded?.questions, [question]);
        expect(viewModel.isLoading, isFalse);
        expect(viewModel.error, isNull);
        expect(notifications, 2);
        viewModel.dispose();
      },
    );

    test(
      'converts an app exception to an error and clears loading state',
      () async {
        final repository = FakeQuestionRepository()
          ..onGetQuestions =
              ({
                required String category,
                required String difficulty,
                required int count,
              }) async => throw const NetworkException('offline');
        final viewModel = QuizLoaderViewModel(repository);
        var notifications = 0;
        viewModel.addListener(() => notifications++);

        final loaded = await viewModel.load(
          category: 'History',
          difficulty: 'Medium',
          count: 10,
        );

        expect(loaded, isNull);
        expect(viewModel.error, 'offline');
        expect(viewModel.isLoading, isFalse);
        expect(notifications, 2);
        viewModel.dispose();
      },
    );

    test('clears a previous error when starting another load', () async {
      var shouldFail = true;
      final repository = FakeQuestionRepository()
        ..onGetQuestions =
            ({
              required String category,
              required String difficulty,
              required int count,
            }) async {
              if (shouldFail) throw const NetworkException('offline');
              return const QuizSet([question], QuestionSource.cache);
            };
      final viewModel = QuizLoaderViewModel(repository);

      expect(
        await viewModel.load(category: 'History', difficulty: 'Easy', count: 3),
        isNull,
      );
      expect(viewModel.error, 'offline');

      shouldFail = false;
      final loaded = await viewModel.load(
        category: 'History',
        difficulty: 'Easy',
        count: 3,
      );

      expect(loaded?.source, QuestionSource.cache);
      expect(viewModel.error, isNull);
      expect(viewModel.isLoading, isFalse);
      viewModel.dispose();
    });

    test(
      'propagates unexpected errors and still clears loading state',
      () async {
        final repository = FakeQuestionRepository()
          ..onGetQuestions =
              ({
                required String category,
                required String difficulty,
                required int count,
              }) async => throw StateError('unexpected');
        final viewModel = QuizLoaderViewModel(repository);

        await expectLater(
          viewModel.load(category: 'Science', difficulty: 'Easy', count: 1),
          throwsA(isA<StateError>()),
        );

        expect(viewModel.isLoading, isFalse);
        viewModel.dispose();
      },
    );
  });

  group('MatchHistoryViewModel', () {
    test(
      'loads match history and stats while notifying on start and finish',
      () async {
        final historyCompletion = Completer<List<MatchRecord>>();
        final statsCompletion = Completer<Map<String, num>>();
        final repository = FakeMatchRepository()
          ..onHistory = (() => historyCompletion.future)
          ..onStats = (() => statsCompletion.future);
        final viewModel = MatchHistoryViewModel(repository);
        var notifications = 0;
        viewModel.addListener(() => notifications++);

        final loading = viewModel.load();

        expect(viewModel.isLoading, isTrue);
        historyCompletion.complete([match]);
        await Future<void>.delayed(Duration.zero);
        expect(viewModel.matches, [match]);
        expect(viewModel.isLoading, isTrue);

        statsCompletion.complete({'games': 1, 'score': 100, 'accuracy': 0.8});
        await loading;

        expect(viewModel.stats, {'games': 1, 'score': 100, 'accuracy': 0.8});
        expect(viewModel.isLoading, isFalse);
        expect(notifications, 2);
        viewModel.dispose();
      },
    );

    test('forwards answer lookup to the repository', () async {
      String? requestedMatchId;
      final repository = FakeMatchRepository()
        ..onAnswers = (id) async {
          requestedMatchId = id;
          return [matchAnswer];
        };
      final viewModel = MatchHistoryViewModel(repository);

      final answers = await viewModel.answersOf(match);

      expect(requestedMatchId, 'match-1');
      expect(answers, hasLength(1));
      expect(answers.single.question, matchAnswer.question);
      viewModel.dispose();
    });

    test('clears loading and propagates repository failures', () async {
      final repository = FakeMatchRepository()
        ..onHistory = (() async {
          throw StateError('database unavailable');
        })
        ..onStats = (() async => const {});
      final viewModel = MatchHistoryViewModel(repository);
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await expectLater(viewModel.load(), throwsA(isA<StateError>()));

      expect(viewModel.isLoading, isFalse);
      expect(notifications, 2);
      viewModel.dispose();
    });
  });
}
