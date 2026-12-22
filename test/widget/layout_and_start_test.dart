import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/splash/splash_screen.dart';

class SilentVoiceService implements VoiceService {
  @override
  final ValueNotifier<bool> enabled = ValueNotifier(false);

  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnusedMatchRepository implements MatchRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnusedNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const questions = [
  QuizQuestion(
    question: 'Which planet is red?',
    options: ['Mars', 'Venus', 'Jupiter', 'Saturn'],
    correctAnswerIndex: 0,
  ),
];

Future<void> pumpQuestion(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<VoiceService>(create: (_) => SilentVoiceService()),
        Provider<MatchRepository>(create: (_) => UnusedMatchRepository()),
        Provider<NotificationService>(create: (_) => UnusedNotificationService()),
      ],
      child: const MaterialApp(home: QuestionScreen(questions: questions)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}

Offset topLeftOf(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text));

void main() {
  group('Question screen layout', () {
    testWidgets('lists the options in one column on a phone', (tester) async {
      await pumpQuestion(tester, const Size(390, 844));

      expect(topLeftOf(tester, 'Venus').dx, topLeftOf(tester, 'Mars').dx);
      expect(topLeftOf(tester, 'Venus').dy, greaterThan(topLeftOf(tester, 'Mars').dy));
      await tester.pumpWidget(const SizedBox()); // stops the countdown
    });

    for (final (name, size) in [
      ('a tablet', Size(800, 1280)),
      ('landscape', Size(844, 390)),
    ]) {
      testWidgets('shows a 2x2 grid on $name', (tester) async {
        await pumpQuestion(tester, size);

        final a = topLeftOf(tester, 'Mars');
        final b = topLeftOf(tester, 'Venus');
        final c = topLeftOf(tester, 'Jupiter');
        final d = topLeftOf(tester, 'Saturn');
        expect(b.dy, a.dy);
        expect(b.dx, greaterThan(a.dx));
        expect(c.dx, a.dx);
        expect(c.dy, greaterThan(a.dy));
        expect(d, Offset(b.dx, c.dy));
        // All four answers are on screen without scrolling.
        expect(tester.getBottomLeft(find.text('Saturn')).dy, lessThan(size.height));
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('keeps the countdown when the phone is rotated', (tester) async {
      await pumpQuestion(tester, const Size(390, 844));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('17 sec'), findsOneWidget);

      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();

      expect(find.text('17 sec'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Start-up', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'theme': 'light'});
      await AppStorage.init();
    });
    tearDown(() => themeNotifier.value = ThemeMode.dark);

    testWidgets('shows the splash screen with the saved theme', (tester) async {
      await tester.pumpWidget(const MyApp(ready: false));
      await tester.pump();

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(themeNotifier.value, ThemeMode.light);
    });

    test('saves a theme change for the next start', () async {
      themeNotifier.value = ThemeMode.system;
      await AppStorage.init();

      expect(themeNotifier.value, ThemeMode.system);
    });

    testWidgets('offers guest mode and password recovery', (tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Continue as guest'), findsOneWidget);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('SEND RESET LINK'), findsOneWidget);
    });
  });
}
