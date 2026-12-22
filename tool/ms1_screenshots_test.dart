// Renders every screen of the app in light + dark theme, on a phone
// (portrait) and a tablet (landscape) canvas, and writes PNG files to
// docs/milestone1/screenshots/. Used to build the Milestone 1 report.
//
// Run:  flutter test tool/ms1_screenshots_test.dart
//
// The repositories are replaced with small fakes so no network, Firebase or
// SQLite is needed; the UI code itself is the real app code.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/auth/login_success_dialog.dart';
import 'package:quiz_arena/views/auth/signup_screen.dart';
import 'package:quiz_arena/views/game/game_mode_screen.dart';
import 'package:quiz_arena/views/game/game_setup_screen.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/home/main_navigation_screen.dart';

const _outDir = 'docs/milestone1/screenshots';

class _FakeCategories implements CategoryRepository {
  @override
  Future<List<TriviaCategory>> load() async => const [
        TriviaCategory(id: 9, name: 'General Knowledge'),
        TriviaCategory(id: 17, name: 'Science & Nature'),
        TriviaCategory(id: 21, name: 'Sports'),
        TriviaCategory(id: 23, name: 'History'),
        TriviaCategory(id: 22, name: 'Geography'),
      ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeQuestions implements QuestionRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeAuth implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Sample data shown by the leaderboard and results screenshots.
var _entries = const <LeaderboardEntry>[];
var _records = const <MatchRecord>[];

class _FakeMatches implements MatchRepository {
  @override
  final ValueNotifier<int> changes = ValueNotifier(0);

  @override
  Future<List<MatchRecord>> history({int limit = 100}) async => _records;

  @override
  Future<Map<String, num>> stats() async => {
        'games': _records.length,
        'score': _records.fold(0, (sum, m) => sum + m.score),
        'accuracy': _records.isEmpty
            ? 0.0
            : _records.fold(0.0, (sum, m) => sum + m.accuracy) / _records.length,
      };

  @override
  Future<int> streak(DateTime now) async => _records.length;

  @override
  Future<bool> playedDailyChallenge(DateTime now) async => false;

  @override
  dynamic noSuchMethod(Invocation i) => Completer<Never>().future;
}

class _FakeLeaderboard implements LeaderboardRepository {
  @override
  Future<Ranking> global() async => Ranking(_entries, online: true);

  @override
  Future<Ranking> weekly({DateTime? now}) async => Ranking(_entries, online: true);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeChallenges implements ChallengeRepository {
  @override
  bool get isAvailable => false;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeNotifications implements NotificationService {
  @override
  final ValueNotifier<String?> tapped = ValueNotifier(null);

  @override
  dynamic noSuchMethod(Invocation i) => Completer<Never>().future;
}

class _FakeVoice implements VoiceService {
  @override
  final ValueNotifier<bool> enabled = ValueNotifier(false);

  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _questions = [
  QuizQuestion(
    question: 'Which planet is known as the Red Planet?',
    options: ['Venus', 'Mars', 'Jupiter', 'Mercury'],
    correctAnswerIndex: 1,
  ),
  QuizQuestion(
    question: 'Who painted the Mona Lisa?',
    options: ['Michelangelo', 'Raphael', 'Leonardo da Vinci', 'Donatello'],
    correctAnswerIndex: 2,
  ),
];

class _Device {
  final String name;
  final Size logical;
  final double ratio;
  const _Device(this.name, this.logical, this.ratio);
}

const _devices = [
  _Device('phone', Size(392, 850), 2.0),
  _Device('tablet', Size(1280, 800), 1.0),
];

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async =>
      ByteData.sublistView(await File('$dir/$n').readAsBytes());

  final roboto = FontLoader('Roboto');
  for (final n in [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-light.ttf',
    'roboto-black.ttf',
    'roboto-italic.ttf',
  ]) {
    roboto.addFont(f(n));
  }
  await roboto.load();
  // A real phone falls back to its emoji font; the test engine has none.
  final emoji = File('C:/Windows/Fonts/seguiemj.ttf');
  if (emoji.existsSync()) {
    await (FontLoader('Emoji')
          ..addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync()))))
        .load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(f('materialicons-regular.otf'));
  await icons.load();
}

final _boundary = GlobalKey();
final _nav = GlobalKey<NavigatorState>();

ThemeData _withEmoji(ThemeData t) => t.copyWith(
    textTheme: t.textTheme.apply(fontFamilyFallback: const ['Emoji']));

Widget _app(Widget home, ThemeMode mode) {
  return MultiProvider(
    providers: [
      Provider<CategoryRepository>.value(value: _FakeCategories()),
      Provider<QuestionRepository>.value(value: _FakeQuestions()),
      Provider<AuthRepository>.value(value: _FakeAuth()),
      Provider<MatchRepository>.value(value: _FakeMatches()),
      Provider<LeaderboardRepository>.value(value: _FakeLeaderboard()),
      Provider<ChallengeRepository>.value(value: _FakeChallenges()),
      Provider<NotificationService>.value(value: _FakeNotifications()),
      Provider<VoiceService>.value(value: _FakeVoice()),
    ],
    child: RepaintBoundary(
      key: _boundary,
      child: MaterialApp(
        navigatorKey: _nav,
        debugShowCheckedModeBanner: false,
        theme: _withEmoji(AppTheme.light()),
        darkTheme: _withEmoji(AppTheme.dark()),
        themeMode: mode,
        home: home,
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester, [int ms = 2500]) async {
  // Let images decode (real async) and animations finish (fake time).
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _snap(WidgetTester tester, String file, double ratio) async {
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  File('$_outDir/$file.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!);
}

/// One capture scenario: builds [home], then runs [prepare] (taps etc.).
class _Shot {
  final String id;
  final Widget Function() home;
  final Future<void> Function(WidgetTester t)? prepare;
  final int settleMs;
  const _Shot(this.id, this.home, {this.prepare, this.settleMs = 2500});
}

Future<void> _tapTab(WidgetTester t, String label) async {
  await t.tap(find.descendant(
      of: find.byType(NavigationBar), matching: find.text(label)));
  await _settle(t, 1500);
}

MatchRecord _record(String mode, String category, String difficulty,
        int score, int correct, DateTime date) =>
    MatchRecord(
      id: '$mode-$date',
      playerId: null,
      playerName: 'Basil',
      mode: mode,
      category: category,
      difficulty: difficulty,
      score: score,
      correct: correct,
      total: 10,
      weekId: '2026-W49',
      playedAt: date,
    );

void _seedData() {
  AppStorage.playerName = 'Basil';
  _entries = const [
    LeaderboardEntry(name: 'Omar', score: 340, games: 6),
    LeaderboardEntry(name: 'Basil', score: 290, games: 5),
    LeaderboardEntry(name: 'Seif', score: 250, games: 4),
    LeaderboardEntry(name: 'Mariam', score: 180, games: 3),
    LeaderboardEntry(name: 'Youssef', score: 120, games: 2),
  ];
  _records = [
    _record('Solo', 'Science & Nature', 'Medium', 80, 8,
        DateTime(2026, 12, 6, 18, 30)),
    _record('Pass & Play', 'History', 'Hard', 60, 6,
        DateTime(2026, 12, 5, 21, 10)),
    _record('Daily Challenge', 'General Knowledge', 'Easy', 90, 9,
        DateTime(2026, 12, 4, 9, 45)),
  ];
}

void _clearData() {
  AppStorage.playerName = 'Basil';
  _entries = const [];
  _records = const [];
}

final _shots = <_Shot>[
  _Shot('01_login', () => const LoginScreen()),
  _Shot('02_signup', () => const SignupScreen()),
  _Shot('03_login_success', () => const LoginScreen(), settleMs: 1200,
      prepare: (t) async {
    showDialog<void>(
      context: _nav.currentContext!,
      barrierDismissible: false,
      builder: (_) => const LoginSuccessDialog(),
    );
    await _settle(t, 700);
  }),
  _Shot('04_home', () => const MainNavigationScreen()),
  _Shot('05_game_tab', () => const MainNavigationScreen(),
      prepare: (t) => _tapTab(t, 'Game')),
  _Shot('06_game_setup_solo', () => const GameSetupScreen(modeName: 'Solo')),
  _Shot('07_game_setup_pass_and_play',
      () => const GameSetupScreen(modeName: 'Pass & Play')),
  _Shot('08_game_mode', () => const GameModeScreen(
        modeName: 'Solo',
        category: 'Science & Nature',
        difficulty: 'Medium',
        questionCount: 10,
      )),
  _Shot('09_question', () => const QuestionScreen(
        questions: _questions,
        setup: QuizSetup(category: 'Science & Nature')),
      settleMs: 3000),
  _Shot('10_question_answered', () => const QuestionScreen(
        questions: _questions,
        setup: QuizSetup(category: 'Science & Nature')),
      settleMs: 1000, prepare: (t) async {
    await t.tap(find.text('Mars'));
    await t.pump(const Duration(milliseconds: 400));
  }),
  _Shot('11_question_result', () => const QuestionScreen(
        questions: _questions,
        setup: QuizSetup(category: 'Science & Nature')),
      settleMs: 500, prepare: (t) async {
    await t.tap(find.text('Mars'));
    await _settle(t, 1500);
    await t.tap(find.text('Leonardo da Vinci'));
    await _settle(t, 3000);
  }),
  _Shot('12_leaderboard_empty', () => const MainNavigationScreen(),
      prepare: (t) => _tapTab(t, 'Leaderboard')),
  _Shot('13_results_empty', () => const MainNavigationScreen(),
      prepare: (t) => _tapTab(t, 'Results')),
  _Shot('14_leaderboard_ranking', () => const MainNavigationScreen(),
      prepare: (t) async {
    _seedData();
    await _tapTab(t, 'Leaderboard');
    await _settle(t, 2500);
  }),
  _Shot('15_results_history', () => const MainNavigationScreen(),
      prepare: (t) async {
    _seedData();
    await _tapTab(t, 'Results');
    await _settle(t, 2500);
  }),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  for (final shot in _shots) {
    for (final device in _devices) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final name =
            '${shot.id}_${device.name}_${mode == ThemeMode.light ? 'light' : 'dark'}';
        testWidgets(name, (tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = device.logical;
          addTearDown(tester.view.reset);
          _clearData();
          themeNotifier.value = mode;

          await tester.pumpWidget(_app(shot.home(), mode));
          await _settle(tester, shot.settleMs);
          if (shot.prepare != null) await shot.prepare!(tester);
          await _snap(tester, name, device.ratio);

          // Dispose the screen so its timers/controllers are cancelled.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        });
      }
    }
  }
}
