import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/game/game_setup_screen.dart';
import 'package:quiz_arena/views/widgets/password_rules_hint.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class FakeAuthRepository implements AuthRepository {
  int loginCalls = 0;
  String? loginResult = 'Wrong email or password';

  @override
  Future<String?> login(String email, String password) async {
    loginCalls++;
    return loginResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<TriviaCategory>> load() async => const [
    TriviaCategory(id: 17, name: 'Science'),
    TriviaCategory(id: 23, name: 'History'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeQuestionRepository implements QuestionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpGameSetup(WidgetTester tester, String mode) async {
  await tester.pumpWidget(
    Provider<CategoryRepository>(
      create: (_) => FakeCategoryRepository(),
      child: Provider<QuestionRepository>(
        create: (_) => FakeQuestionRepository(),
        child: MaterialApp(home: GameSetupScreen(modeName: mode)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder textFieldWithHint(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

void main() {
  setUp(() {
    themeNotifier.value = ThemeMode.dark;
  });

  tearDown(() {
    themeNotifier.value = ThemeMode.dark;
  });

  group('LoginScreen', () {
    testWidgets('shows a validation message without calling authentication', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      await tester.pumpWidget(
        Provider<AuthRepository>.value(
          value: auth,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.tap(find.text('LOGIN'));
      await tester.pump();

      expect(find.text('Please fill in all fields'), findsOneWidget);
      expect(auth.loginCalls, 0);
    });

    testWidgets('submits validly formatted credentials and shows auth errors', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      await tester.pumpWidget(
        Provider<AuthRepository>.value(
          value: auth,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'nora@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'Password1!');
      await tester.tap(find.text('LOGIN'));
      await tester.pump();

      expect(auth.loginCalls, 1);
      expect(find.text('Wrong email or password'), findsOneWidget);
    });
  });

  group('GameSetupScreen', () {
    testWidgets('rejects empty pass-and-play player names', (tester) async {
      await pumpGameSetup(tester, 'Pass & Play');

      await tester.ensureVisible(find.text('START GAME'));
      await tester.tap(find.text('START GAME'));
      await tester.pump();

      expect(find.text('Please enter all player names'), findsOneWidget);
    });

    testWidgets('allows adding players up to four', (tester) async {
      await pumpGameSetup(tester, 'Pass & Play');

      await tester.ensureVisible(find.text('Add Player'));
      await tester.tap(find.text('Add Player'));
      await tester.pump();
      await tester.ensureVisible(find.text('Add Player'));
      await tester.tap(find.text('Add Player'));
      await tester.pump();

      expect(find.text('4/4 Players'), findsOneWidget);
      expect(textFieldWithHint('Player 4 Name'), findsOneWidget);
      expect(find.text('Add Player'), findsNothing);
    });

    testWidgets('passes selected setup and player names to the game screen', (
      tester,
    ) async {
      await pumpGameSetup(tester, 'Pass & Play');

      final playerOne = textFieldWithHint('Player 1 Name');
      await tester.ensureVisible(playerOne);
      await tester.enterText(playerOne, 'Nora');
      final playerTwo = textFieldWithHint('Player 2 Name');
      await tester.ensureVisible(playerTwo);
      await tester.enterText(playerTwo, 'Omar');
      await tester.ensureVisible(find.text('Hard'));
      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('START GAME'));
      await tester.tap(find.text('START GAME'));
      await tester.pumpAndSettle();

      expect(find.text('Nora, Omar'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Science'), findsWidgets);
    });
  });

  group('Shared widgets', () {
    testWidgets('theme toggle switches between dark and light mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ThemeToggleButton())),
      );

      expect(themeNotifier.value, ThemeMode.dark);
      expect(find.byTooltip('Bright Mode'), findsOneWidget);

      await tester.tap(find.byTooltip('Bright Mode'));
      await tester.pump();

      expect(themeNotifier.value, ThemeMode.light);
      expect(find.byTooltip('Dark Mode'), findsOneWidget);
    });

    testWidgets('password hint updates rule indicators', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PasswordRulesHint(password: 'Password1!')),
        ),
      );

      expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
      expect(find.text('At least 8 characters'), findsOneWidget);
      expect(find.text('One capital letter'), findsOneWidget);
      expect(find.text('One special character'), findsOneWidget);
    });
  });
}
