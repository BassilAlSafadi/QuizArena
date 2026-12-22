import 'package:flutter/material.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/core/utils/voice_command_parser.dart';
import 'package:quiz_arena/views/challenges/challenges_screen.dart';
import 'package:quiz_arena/views/game/game_mode_screen.dart';
import 'package:quiz_arena/views/game/game_setup_screen.dart';
import 'package:quiz_arena/views/packs/packs_screen.dart';

/// Lets notification taps navigate from outside the widget tree.
final navigatorKey = GlobalKey<NavigatorState>();

/// Selected bottom-navigation tab.
final ValueNotifier<int> mainTab = ValueNotifier(0);

class MainTabs {
  static const home = 0;
  static const game = 1;
  static const leaderboard = 2;
  static const results = 3;
  static const profile = 4;
}

Future<void> _push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

/// Opens the first screen of a game mode.
Future<void> openMode(BuildContext context, String mode) => _push(
      context,
      switch (mode) {
        QuizSetup.challenge => const ChallengesScreen(),
        QuizSetup.customPack => const PacksScreen(),
        QuizSetup.daily => const GameModeScreen(
            modeName: QuizSetup.daily,
            category: 'General Knowledge',
            difficulty: 'Medium',
            questionCount: 10,
          ),
        _ => GameSetupScreen(modeName: mode),
      },
    );

void _goToTab(BuildContext context, int tab) {
  Navigator.popUntil(context, (route) => route.isFirst);
  mainTab.value = tab;
}

/// Carries out a spoken command. "Start game" is handled by the setup screen.
void runVoiceCommand(BuildContext context, VoiceCommand command) {
  switch (command) {
    case VoiceCommand.home:
      _goToTab(context, MainTabs.home);
    case VoiceCommand.game:
      _goToTab(context, MainTabs.game);
    case VoiceCommand.leaderboard:
      _goToTab(context, MainTabs.leaderboard);
    case VoiceCommand.results:
      _goToTab(context, MainTabs.results);
    case VoiceCommand.profile:
      _goToTab(context, MainTabs.profile);
    case VoiceCommand.solo:
      openMode(context, QuizSetup.solo);
    case VoiceCommand.passAndPlay:
      openMode(context, QuizSetup.passAndPlay);
    case VoiceCommand.daily:
      openMode(context, QuizSetup.daily);
    case VoiceCommand.challenges:
      openMode(context, QuizSetup.challenge);
    case VoiceCommand.packs:
      openMode(context, QuizSetup.customPack);
    case VoiceCommand.startGame:
      openMode(context, QuizSetup.solo);
    case VoiceCommand.darkMode:
      themeNotifier.value = ThemeMode.dark;
    case VoiceCommand.lightMode:
      themeNotifier.value = ThemeMode.light;
    case VoiceCommand.back:
      Navigator.maybePop(context);
  }
}

/// Opens the screen a tapped notification is about.
void openNotification(BuildContext context, String payload) {
  switch (payload) {
    case NotificationService.dailyPayload:
      openMode(context, QuizSetup.daily);
    case NotificationService.streakPayload:
      _goToTab(context, MainTabs.game);
    case NotificationService.receivedPayload:
      _push(context, const ChallengesScreen());
    case NotificationService.resultPayload:
      _push(context, const ChallengesScreen(showSent: true));
  }
}
