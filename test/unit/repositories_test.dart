import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/database/api_cache_dao.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/cached_questions_dao.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/remote/gemini_api.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

class StubTriviaApi implements TriviaApi {
  List<TriviaCategory> categories = [];
  Object? categoryFailure;
  final List<({int amount, String bucket, int level, int? categoryId})>
  questionRequests = [];
  final List<List<QuizQuestion>> questionResponses = [];
  Object? questionFailure;

  @override
  Future<List<TriviaCategory>> fetchCategories() async {
    if (categoryFailure case final error?) throw error;
    return categories;
  }

  @override
  Future<List<QuizQuestion>> fetchQuestions({
    required int amount,
    required String bucket,
    required int level,
    int? categoryId,
  }) async {
    questionRequests.add((
      amount: amount,
      bucket: bucket,
      level: level,
      categoryId: categoryId,
    ));
    if (questionFailure case final error?) throw error;
    return questionResponses.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class StubGeminiApi implements GeminiApi {
  List<QuizQuestion> response = [];
  Object? failure;
  int calls = 0;

  @override
  Future<List<QuizQuestion>> generateQuestions({
    required String category,
    required List<int> levels,
  }) async {
    calls++;
    if (failure case final error?) throw error;
    return response;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class StubSyncTrigger implements SyncTrigger {
  int profileRequests = 0;
  int syncRequests = 0;

  @override
  Future<void> queueProfile({
    required String uid,
    required String name,
    required String email,
  }) async {
    profileRequests++;
  }

  @override
  Future<void> requestSync() async {
    syncRequests++;
  }
}

class StubAuthRepository extends AuthRepository {
  final String? uid;

  StubAuthRepository(super.sync, this.uid);

  @override
  String? get currentUid => uid;
}

class StubFirestoreDataSource implements FirestoreDataSource {
  List<LeaderboardEntry> globalEntries = [];
  List<LeaderboardEntry> weeklyEntries = [];
  DateTime? requestedWeek;
  String? createdBy;
  String? sentTo;
  int? creatorScore;
  String? publishedBy;
  String? submittedBy;
  List<QuizQuestion> challengeQuestions = [];
  Map<String, dynamic>? challengeData;
  List<Map<String, dynamic>> packs = [];

  @override
  Future<List<LeaderboardEntry>> fetchGlobalLeaderboard({
    int limit = 50,
  }) async => globalEntries;

  @override
  Future<List<LeaderboardEntry>> fetchWeeklyLeaderboard(
    DateTime now, {
    int limit = 50,
  }) async {
    requestedWeek = now;
    return weeklyEntries;
  }

  @override
  Future<String> createChallenge({
    required String creatorUid,
    required String creatorName,
    required String category,
    required String difficulty,
    required List<QuizQuestion> questions,
    required String toUid,
    required String toName,
    required int creatorScore,
  }) async {
    createdBy = creatorUid;
    sentTo = toUid;
    this.creatorScore = creatorScore;
    challengeQuestions = questions;
    return 'challenge-1';
  }

  @override
  Future<Map<String, dynamic>?> fetchChallenge(String id) async =>
      id == 'challenge-1' ? challengeData : null;

  @override
  Future<bool> submitChallengeAttempt({
    required String challengeId,
    required String uid,
    required String name,
    required int score,
  }) async {
    submittedBy = uid;
    return true;
  }

  @override
  Future<String> publishPack({
    required String ownerUid,
    required String title,
    required List<QuizQuestion> questions,
  }) async {
    publishedBy = ownerUid;
    return 'pack-1';
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPacks({int limit = 30}) async =>
      packs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const questionA = QuizQuestion(
  question: 'Question A',
  options: ['A1', 'A2', 'A3', 'A4'],
  correctAnswerIndex: 1,
  difficultyLevel: 2,
);

const questionB = QuizQuestion(
  question: 'Question B',
  options: ['B1', 'B2', 'B3', 'B4'],
  correctAnswerIndex: 2,
  difficultyLevel: 4,
);

const answer = MatchAnswer(
  question: 'Question A',
  chosenAnswer: 'A2',
  correctAnswer: 'A2',
  isCorrect: true,
  timeTakenMs: 1200,
);

void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late ApiCacheDao cache;
  late CategoriesDao categoriesTable;
  late CachedQuestionsDao cachedQuestions;
  late StubTriviaApi trivia;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi);
    cache = ApiCacheDao(db);
    categoriesTable = CategoriesDao(db);
    cachedQuestions = CachedQuestionsDao(db, categoriesTable);
    trivia = StubTriviaApi()
      ..categories = const [TriviaCategory(id: 17, name: 'Science')];
  });

  tearDown(() => db.close());

  group('CategoryRepository', () {
    test(
      'fetches categories, caches them locally and resolves category ids',
      () async {
        final repository = CategoryRepository(trivia, cache, categoriesTable);

        final result = await repository.load();

        expect(result.map((c) => (c.id, c.name)), [(17, 'Science')]);
        expect((await categoriesTable.all()).map((c) => (c.id, c.name)), [
          (17, 'Science'),
        ]);
        expect(await repository.idFor('Science'), 17);
        expect(await repository.idFor('Unknown'), isNull);
      },
    );

    test('uses the saved category cache when the API is unavailable', () async {
      final onlineRepository = CategoryRepository(
        trivia,
        cache,
        categoriesTable,
      );
      await onlineRepository.load();

      final offlineApi = StubTriviaApi()
        ..categoryFailure = const NetworkException();
      final offlineRepository = CategoryRepository(
        offlineApi,
        cache,
        categoriesTable,
      );

      expect((await offlineRepository.load()).map((c) => (c.id, c.name)), [
        (17, 'Science'),
      ]);
      expect(await offlineRepository.idFor('Science'), 17);
    });

    test(
      'uses built-in categories when both API and cache are unavailable',
      () async {
        final offlineApi = StubTriviaApi()
          ..categoryFailure = const NetworkException();
        final repository = CategoryRepository(offlineApi, cache);

        expect(await repository.load(), CategoryRepository.builtIn);
        expect(await repository.idFor('Science'), isNull);
      },
    );
  });

  group('QuestionRepository', () {
    test(
      'returns Gemini questions and persists them for offline play',
      () async {
        final gemini = StubGeminiApi()..response = [questionA, questionB];
        final categories = CategoryRepository(trivia, cache, categoriesTable);
        final repository = QuestionRepository(
          gemini,
          trivia,
          categories,
          cache,
          store: cachedQuestions,
          random: Random(1),
        );

        final result = await repository.getQuestions(
          category: 'Science',
          difficulty: 'Medium',
          count: 2,
        );

        expect(result.source, QuestionSource.gemini);
        expect(result.questions.map((q) => q.question), [
          'Question A',
          'Question B',
        ]);
        expect(
          result.questions.every(
            (q) =>
                q.options[q.correctAnswerIndex] ==
                (q.question == 'Question A' ? 'A2' : 'B3'),
          ),
          isTrue,
        );
        expect(await cachedQuestions.count('Science'), 2);
        expect(await categories.idFor('Science'), 17);
        expect(await cache.get('questions|Science|Medium|2'), isNotNull);
      },
    );

    test('falls back to Open Trivia when Gemini fails', () async {
      final gemini = StubGeminiApi()..failure = const ApiAuthException();
      trivia.questionResponses.addAll([
        [questionA],
        [questionB],
      ]);
      final repository = QuestionRepository(
        gemini,
        trivia,
        CategoryRepository(trivia, cache, categoriesTable),
        cache,
        random: Random(2),
      );

      final result = await repository.getQuestions(
        category: 'Science',
        difficulty: 'Medium',
        count: 2,
      );

      expect(result.source, QuestionSource.openTrivia);
      expect(result.questions, hasLength(2));
      expect(trivia.questionRequests, [
        (amount: 1, bucket: 'easy', level: 2, categoryId: 17),
        (amount: 1, bucket: 'hard', level: 4, categoryId: 17),
      ]);
      expect(result.questions.map((q) => q.options[q.correctAnswerIndex]), [
        'A2',
        'B3',
      ]);
    });

    test(
      'uses the local question bank without calling trivia while offline',
      () async {
        await cachedQuestions.addAll('Science', [
          questionA,
          questionB,
        ], triviaId: 17);
        final gemini = StubGeminiApi()..failure = const NetworkException();
        final repository = QuestionRepository(
          gemini,
          trivia,
          CategoryRepository(trivia, cache, categoriesTable),
          cache,
          store: cachedQuestions,
        );

        final result = await repository.getQuestions(
          category: 'Science',
          difficulty: 'Medium',
          count: 2,
        );

        expect(result.source, QuestionSource.cache);
        expect(result.questions, hasLength(2));
        expect(trivia.questionRequests, isEmpty);
        expect(gemini.calls, 1);
      },
    );

    test(
      'throws the last API error if no cached questions are available',
      () async {
        final gemini = StubGeminiApi()
          ..failure = const NetworkException('offline');
        final repository = QuestionRepository(
          gemini,
          trivia,
          CategoryRepository(trivia, cache, categoriesTable),
          cache,
        );

        await expectLater(
          repository.getQuestions(
            category: 'Science',
            difficulty: 'Medium',
            count: 2,
          ),
          throwsA(
            isA<NetworkException>().having(
              (e) => e.message,
              'message',
              'offline',
            ),
          ),
        );
        expect(trivia.questionRequests, isEmpty);
      },
    );
  });

  group('MatchRepository', () {
    GameResult makeResult() => GameResult(
      mode: 'Solo',
      category: 'Science',
      difficulty: 'Medium',
      score: 10,
      correct: 1,
      total: 1,
      date: DateTime(2026, 12, 13),
    );

    test(
      'saves an authenticated match, queues it, and requests sync',
      () async {
        final sync = StubSyncTrigger();
        final repository = MatchRepository(
          MatchesDao(db),
          StubAuthRepository(sync, 'player-1'),
          sync,
        );

        final outcome = await repository.saveGame(
          makeResult(),
          'Nora',
          [answer],
          challengeId: 'challenge-1',
          matchId: 'match-1',
        );

        expect(outcome, SaveOutcome.saved);
        expect(sync.syncRequests, 1);
        final history = await repository.history();
        expect(history, hasLength(1));
        expect(history.single.id, 'match-1');
        expect(history.single.playerId, 'player-1');
        expect(history.single.challengeId, 'challenge-1');
        final savedAnswer = (await repository.answers('match-1')).single;
        expect(savedAnswer.question, answer.question);
        expect(savedAnswer.chosenAnswer, answer.chosenAnswer);
        expect(savedAnswer.correctAnswer, answer.correctAnswer);
        expect(savedAnswer.isCorrect, answer.isCorrect);
        expect(savedAnswer.timeTakenMs, answer.timeTakenMs);
        expect(await PendingScoresDao(db).count(), 1);
        expect(await repository.bestWeeklyScore(DateTime(2026, 12, 13)), 10);
        expect((await repository.stats())['accuracy'], 1);
      },
    );

    test(
      'guest matches stay local and duplicate saves do not re-sync',
      () async {
        final sync = StubSyncTrigger();
        final repository = MatchRepository(
          MatchesDao(db),
          StubAuthRepository(sync, null),
          sync,
        );

        expect(
          await repository.saveGame(makeResult(), 'Guest', [
            answer,
          ], matchId: 'guest-match'),
          SaveOutcome.saved,
        );
        expect(
          await repository.saveGame(makeResult(), 'Guest', [
            answer,
          ], matchId: 'guest-match'),
          SaveOutcome.duplicate,
        );
        expect(sync.syncRequests, 0);
        expect(await PendingScoresDao(db).count(), 0);
        expect(
          (await repository.history()).single.playerId,
          MatchesDao.guestId,
        );
      },
    );
  });

  group('LeaderboardRepository', () {
    late StubFirestoreDataSource remote;

    setUp(() {
      FirebaseBootstrap.ready = true;
      remote = StubFirestoreDataSource();
    });

    tearDown(() => FirebaseBootstrap.ready = false);

    test('returns the global Firestore ranking', () async {
      remote.globalEntries = const [
        LeaderboardEntry(name: 'Nora', score: 500, games: 4),
      ];
      final repository = LeaderboardRepository(() => remote, MatchesDao(db));

      final ranking = await repository.global();

      expect(ranking.online, isTrue);
      expect(ranking.entries.single.name, 'Nora');
      expect(ranking.entries.single.score, 500);
    });

    test('returns weekly scores and forwards the requested date', () async {
      remote.weeklyEntries = const [LeaderboardEntry(name: 'Omar', score: 300)];
      final repository = LeaderboardRepository(() => remote, MatchesDao(db));

      final ranking = await repository.weekly(now: DateTime(2026, 12, 13));

      expect(ranking.entries.single.name, 'Omar');
      expect(remote.requestedWeek, DateTime(2026, 12, 13));
    });

    test('ranks the games on this device when offline', () async {
      FirebaseBootstrap.ready = false;
      final matches = MatchRepository(
        MatchesDao(db),
        StubAuthRepository(StubSyncTrigger(), null),
        StubSyncTrigger(),
      );
      for (final (name, score) in [('Nora', 40), ('Omar', 70), ('Nora', 50)]) {
        await matches.saveGame(
          GameResult(
            mode: 'Solo',
            category: 'Science',
            difficulty: 'Easy',
            score: score,
            correct: 1,
            total: 5,
            date: DateTime(2026, 12, 13),
          ),
          name,
          const [],
        );
      }
      final repository = LeaderboardRepository(() => remote, MatchesDao(db));

      final global = await repository.global();
      final weekly = await repository.weekly(now: DateTime(2026, 12, 13));

      expect(global.online, isFalse);
      // Total score for the global board, best game for the weekly one.
      expect(
        [for (final e in global.entries) '${e.name}:${e.score}'],
        ['Nora:90', 'Omar:70'],
      );
      expect(
        [for (final e in weekly.entries) '${e.name}:${e.score}'],
        ['Omar:70', 'Nora:50'],
      );
    });
  });

  group('ChallengeRepository', () {
    late StubFirestoreDataSource remote;
    late StubSyncTrigger sync;
    late ChallengeRepository repository;

    setUp(() {
      FirebaseBootstrap.ready = true;
      remote = StubFirestoreDataSource()
        ..challengeData = {
          'questions': [questionA.toJson()],
        };
      sync = StubSyncTrigger();
      repository = ChallengeRepository(
        () => remote,
        StubAuthRepository(sync, 'player-1'),
      );
    });

    tearDown(() => FirebaseBootstrap.ready = false);

    test(
      'creates a challenge with the signed-in user and question set',
      () async {
        final id = await repository.createChallenge(
          creatorName: 'Nora',
          category: 'Science',
          difficulty: 'Medium',
          questions: [questionA],
          toUid: 'player-2',
          toName: 'Omar',
          creatorScore: 40,
        );

        expect(id, 'challenge-1');
        expect(remote.createdBy, 'player-1');
        expect(remote.sentTo, 'player-2');
        expect(remote.creatorScore, 40);
        expect(remote.challengeQuestions.single.question, 'Question A');
      },
    );

    test(
      'loads exact challenge questions and submits the first attempt',
      () async {
        final questions = await repository.loadChallengeQuestions(
          'challenge-1',
        );
        final accepted = await repository.submitAttempt(
          challengeId: 'challenge-1',
          name: 'Nora',
          score: 400,
        );

        expect(questions.single.question, 'Question A');
        expect(questions.single.options, questionA.options);
        expect(accepted, isTrue);
        expect(remote.submittedBy, 'player-1');
      },
    );

    test(
      'reports missing challenge and publishes/loads shared packs',
      () async {
        await expectLater(
          repository.loadChallengeQuestions('missing'),
          throwsA(isA<BadRequestException>()),
        );
        expect(await repository.publishPack('My pack', [questionA]), 'pack-1');
        expect(remote.publishedBy, 'player-1');

        remote.packs = [
          {'id': 'shared-1', 'title': 'Shared pack'},
        ];
        expect((await repository.sharedPacks()).single['title'], 'Shared pack');
      },
    );

    test('requires an authenticated Firebase account', () async {
      FirebaseBootstrap.ready = false;
      final unauthenticated = ChallengeRepository(
        () => remote,
        StubAuthRepository(sync, null),
      );

      expect(
        () => unauthenticated.createChallenge(
          creatorName: 'Guest',
          category: 'Science',
          difficulty: 'Easy',
          questions: [questionA],
          toUid: 'player-2',
          toName: 'Omar',
          creatorScore: 0,
        ),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  group('AuthRepository local fallback', () {
    test('rejects a nickname another account already uses', () async {
      SharedPreferences.setMockInitialValues({});
      await AppStorage.init();
      FirebaseBootstrap.ready = false;
      final repository = AuthRepository(StubSyncTrigger());
      await repository.register('Nora', 'nora@example.com', 'Password1!');

      expect(
        await repository.register('NORA', 'other@example.com', 'Password1!'),
        'This nickname is already taken',
      );
      await repository.register('Omar', 'omar@example.com', 'Password1!');
      await repository.login('omar@example.com', 'Password1!');
      expect(
        await repository.changeNickname('nora'),
        'This nickname is already taken',
      );
      expect(
        await repository.changeNickname('ab'),
        'Nickname must be at least 3 characters',
      );
      expect(await repository.changeNickname('Omar K'), isNull);
      expect(AppStorage.playerName, 'Omar K');
    });

    test('a guest session survives a restart and can be left', () async {
      SharedPreferences.setMockInitialValues({});
      await AppStorage.init();
      FirebaseBootstrap.ready = false;
      final repository = AuthRepository(StubSyncTrigger());

      await repository.continueAsGuest();
      await AppStorage.init(); // as after an app restart

      expect(AppStorage.isGuest, isTrue);
      expect(AppStorage.hasSession, isTrue);
      await repository.logout();
      expect(AppStorage.hasSession, isFalse);
    });

    test(
      'registers, authenticates and clears the local user session',
      () async {
        SharedPreferences.setMockInitialValues({});
        await AppStorage.init();
        FirebaseBootstrap.ready = false;
        final repository = AuthRepository(StubSyncTrigger());

        expect(
          await repository.register('Nora', 'nora@example.com', 'Password1!'),
          isNull,
        );
        expect(
          await repository.register('Other', 'NORA@example.com', 'Password1!'),
          'An account with this email already exists',
        );
        expect(
          await repository.login('nora@example.com', 'wrong'),
          'Wrong email or password',
        );
        expect(
          await repository.login('nora@example.com', 'Password1!'),
          isNull,
        );
        expect(AppStorage.currentEmail, 'nora@example.com');
        expect(AppStorage.playerName, 'Nora');

        await repository.logout();

        expect(AppStorage.currentEmail, isNull);
      },
    );
  });
}
