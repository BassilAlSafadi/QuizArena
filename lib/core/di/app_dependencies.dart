import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/network/connectivity_service.dart';
import 'package:quiz_arena/core/network/dio_client.dart';
import 'package:quiz_arena/data/local/database/api_cache_dao.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/cached_questions_dao.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/local/database/pending_changes_dao.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/remote/gemini_api.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';

/// Wires the layers together once at start-up and exposes them with Provider.
class AppDependencies {
  final AppConfig config;
  final Dio dio;
  final SyncService sync;
  final AuthRepository auth;
  final CategoryRepository categories;
  final QuestionRepository questions;
  final MatchRepository matches;
  final PackRepository packs;
  final LeaderboardRepository leaderboard;
  final ChallengeRepository challenges;

  AppDependencies._(this.config, this.dio, this.sync, this.auth, this.categories,
      this.questions, this.matches, this.packs, this.leaderboard, this.challenges);

  static Future<AppDependencies> create() async {
    final config = AppConfig.fromEnvironment();
    final dio = DioClient.create(config);
    final database = await AppDatabase.open();
    final cache = ApiCacheDao(database);
    final queue = PendingChangesDao(database);
    final categoriesTable = CategoriesDao(database);

    FirestoreDataSource? firestore; // created lazily, only after Firebase.init
    FirestoreDataSource? remote() => firestore ??= FirestoreDataSource();

    final trivia = TriviaApi(dio, config);
    final categories = CategoryRepository(trivia, cache, categoriesTable);
    final questions = QuestionRepository(
        GeminiApi(dio, config), trivia, categories, cache,
        store: CachedQuestionsDao(database, categoriesTable));
    final matchesTable = MatchesDao(database);
    final leaderboard = LeaderboardRepository(remote, matchesTable);
    final sync = SyncService(queue, PendingScoresDao(database), remote, ConnectivityService());
    final auth = AuthRepository(sync, remote: remote);
    final challenges =
        ChallengeRepository(remote, auth, queueAttempt: sync.queueAttempt);
    return AppDependencies._(config, dio, sync, auth, categories, questions,
        MatchRepository(matchesTable, auth, sync),
        PackRepository(QuestionPacksDao(database), challenges), leaderboard, challenges);
  }

  List<SingleChildWidget> get providers => [
        Provider<AppConfig>.value(value: config),
        Provider<AuthRepository>.value(value: auth),
        Provider<CategoryRepository>.value(value: categories),
        Provider<QuestionRepository>.value(value: questions),
        Provider<MatchRepository>.value(value: matches),
        Provider<PackRepository>.value(value: packs),
        Provider<LeaderboardRepository>.value(value: leaderboard),
        Provider<ChallengeRepository>.value(value: challenges),
        Provider<SyncService>.value(value: sync),
      ];
}
