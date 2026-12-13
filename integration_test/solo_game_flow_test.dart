import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/database/api_cache_dao.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/cached_questions_dao.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/local/results_store.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/remote/gemini_api.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';
import 'package:quiz_arena/views/game/game_tab_screen.dart';

class IntegrationCategoryRepository implements CategoryRepository {
  @override
  Future<List<TriviaCategory>> load() async => const [
    TriviaCategory(id: 17, name: 'Science'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class IntegrationQuestionRepository implements QuestionRepository {
  final List<QuizQuestion> questions;
  IntegrationQuestionRepository(this.questions);

  @override
  Future<QuizSet> getQuestions({
    required String category,
    required String difficulty,
    required int count,
  }) async {
    if (count != questions.length) {
      throw StateError('Expected $count questions, got ${questions.length}.');
    }
    return QuizSet(questions, QuestionSource.cache);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class OfflineGeminiApi implements GeminiApi {
  @override
  Future<List<QuizQuestion>> generateQuestions({
    required String category,
    required List<int> levels,
  }) async => throw const NetworkException('offline');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnusedTriviaApi implements TriviaApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class IntegrationAuthRepository implements AuthRepository {
  @override
  String? get currentUid => 'integration-player';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class IntegrationSyncTrigger implements SyncTrigger {
  int syncRequests = 0;

  @override
  Future<void> queueProfile({
    required String uid,
    required String name,
    required String email,
  }) async {}

  @override
  Future<void> requestSync() async {
    syncRequests++;
  }
}

class IntegrationVoiceService implements VoiceService {
  @override
  final ValueNotifier<bool> enabled = ValueNotifier(false);

  @override
  Future<void> stop() async {}

  @override
  Future<void> readAndListen({
    required String question,
    required List<String> options,
    required bool Function(int index) isHidden,
    required void Function(int index) onAnswer,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class IntegrationNotificationService implements NotificationService {
  int finishedGames = 0;

  @override
  Future<void> onGameFinished({
    Duration warnAfter = const Duration(hours: 20),
  }) async {
    finishedGames++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpGameApp(
  WidgetTester tester, {
  required QuestionRepository questionRepository,
  required MatchRepository matches,
  required VoiceService voice,
  required NotificationService notifications,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CategoryRepository>(
          create: (_) => IntegrationCategoryRepository(),
        ),
        Provider<QuestionRepository>.value(value: questionRepository),
        Provider<MatchRepository>.value(value: matches),
        Provider<VoiceService>.value(value: voice),
        Provider<NotificationService>.value(value: notifications),
      ],
      child: const MaterialApp(home: GameTabScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> startSoloGame(WidgetTester tester) async {
  await tester.tap(find.text('Solo').first);
  await tester.pumpAndSettle();
  expect(find.text('Game Setup'), findsOneWidget);

  await tester.tap(find.text('10 Questions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('5 Questions').last);
  await tester.pumpAndSettle();

  await tester.ensureVisible(find.text('START GAME'));
  await tester.tap(find.text('START GAME'));
  await tester.pumpAndSettle();
  expect(find.text('Get ready to play!'), findsOneWidget);

  await tester.tap(find.text('START GAME'));
  await tester.pumpAndSettle();
  expect(find.text('Question 1/5'), findsOneWidget);
}

Future<void> answerAllQuestionsCorrectly(
  WidgetTester tester,
  List<QuizQuestion> questions,
) async {
  for (var i = 1; i <= questions.length; i++) {
    final correctOption = find.text('Correct answer $i');
    await tester.ensureVisible(correctOption);
    await tester.tap(correctOption);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late MatchRepository matches;
  late PendingScoresDao pendingScores;
  late IntegrationSyncTrigger sync;
  late IntegrationNotificationService notifications;
  late List<QuizQuestion> questions;

  setUp(() async {
    database = await AppDatabase.open(
      path: inMemoryDatabasePath,
      password: 'integration-test',
    );
    pendingScores = PendingScoresDao(database);
    sync = IntegrationSyncTrigger();
    matches = MatchRepository(
      MatchesDao(database),
      IntegrationAuthRepository(),
      sync,
    );
    notifications = IntegrationNotificationService();
    questions = [
      for (var i = 1; i <= 5; i++)
        QuizQuestion(
          question: 'Integration question $i',
          options: [
            'Correct answer $i',
            'Wrong answer A',
            'Wrong answer B',
            'Wrong answer C',
          ],
          correctAnswerIndex: 0,
          difficultyLevel: i,
        ),
    ];
    ResultsStore.results.value = [];
    LeaderboardStore.entries.value = [];
    LeaderboardStore.currentPlayer = 'Integration Player';
  });

  tearDown(() async {
    await database.close();
    ResultsStore.results.value = [];
    LeaderboardStore.entries.value = [];
    LeaderboardStore.currentPlayer = LeaderboardStore.defaultPlayer;
  });

  testWidgets('solo game saves result history and queues leaderboard score', (
    tester,
  ) async {
    await pumpGameApp(
      tester,
      questionRepository: IntegrationQuestionRepository(questions),
      matches: matches,
      voice: IntegrationVoiceService(),
      notifications: notifications,
    );
    await startSoloGame(tester);
    await answerAllQuestionsCorrectly(tester, questions);

    expect(find.text('Quiz Completed!'), findsOneWidget);
    expect(ResultsStore.results.value, hasLength(1));
    expect(ResultsStore.results.value.single.score, 50);
    expect(notifications.finishedGames, 1);
    expect(sync.syncRequests, 1);

    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 20; attempt++) {
        if ((await matches.history()).isNotEmpty &&
            await pendingScores.count() == 1) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });

    final history = await tester.runAsync(() => matches.history());
    final answers = await tester.runAsync(
      () => matches.answers(history!.single.id),
    );
    final queued = await tester.runAsync(() => pendingScores.all());

    expect(history, hasLength(1));
    expect(history!.single.playerName, 'Integration Player');
    expect(history.single.score, 50);
    expect(history.single.correct, 5);
    expect(history.single.total, 5);
    expect(answers, hasLength(5));
    expect(answers!.every((answer) => answer.isCorrect), isTrue);
    expect(queued, hasLength(1));
    expect(queued!.single.score, 50);
    expect(queued.single.playerId, 'integration-player');
  });

  testWidgets('solo game loads cached questions when remote APIs are offline', (
    tester,
  ) async {
    final categoriesTable = CategoriesDao(database);
    final cachedQuestions = CachedQuestionsDao(database, categoriesTable);
    await cachedQuestions.addAll('Science', questions, triviaId: 17);
    final questionRepository = QuestionRepository(
      OfflineGeminiApi(),
      UnusedTriviaApi(),
      IntegrationCategoryRepository(),
      ApiCacheDao(database),
      store: cachedQuestions,
    );

    await pumpGameApp(
      tester,
      questionRepository: questionRepository,
      matches: matches,
      voice: IntegrationVoiceService(),
      notifications: notifications,
    );
    await startSoloGame(tester);

    expect(find.text('Offline - playing saved questions.'), findsOneWidget);
    expect(find.text('Integration question 1'), findsOneWidget);
    await answerAllQuestionsCorrectly(tester, questions);

    expect(find.text('Quiz Completed!'), findsOneWidget);
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 20; attempt++) {
        if ((await matches.history()).isNotEmpty &&
            await pendingScores.count() == 1) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });

    final history = await tester.runAsync(() => matches.history());
    final remainingQuestionCount = await tester.runAsync(
      () => cachedQuestions.count('Science'),
    );
    final queuedCount = await tester.runAsync(() => pendingScores.count());

    expect(history, hasLength(1));
    expect(history!.single.total, 5);
    expect(history.single.score, 50);
    expect(remainingQuestionCount, 5);
    expect(queuedCount, 1);
    expect(sync.syncRequests, 1);
  });
}
