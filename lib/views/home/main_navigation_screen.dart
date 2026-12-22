import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/services/challenge_watcher.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/views/game/game_tab_screen.dart';
import 'package:quiz_arena/views/home/home_screen.dart';
import 'package:quiz_arena/views/leaderboard/leaderboard_screen.dart';
import 'package:quiz_arena/views/navigation.dart';
import 'package:quiz_arena/views/profile/profile_screen.dart';
import 'package:quiz_arena/views/results/results_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/screen_intro_dialog.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int selectedIndex = 0;
  int previousIndex = 0;

  // Tabs whose introduction popup has already appeared.
  final Set<int> _introShown = {};

  final List<Widget> screens = const [
    HomeScreen(),
    GameTabScreen(),
    LeaderboardScreen(),
    ResultsScreen(),
    ProfileScreen(),
  ];

  static const _destinations = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.sports_esports_outlined, Icons.sports_esports, 'Game'),
    (Icons.emoji_events_outlined, Icons.emoji_events, 'Leaderboard'),
    (Icons.bar_chart_outlined, Icons.bar_chart, 'Results'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  late final NotificationService _notifications;
  late final ChallengeWatcher _watcher;

  @override
  void initState() {
    super.initState();
    mainTab.value = MainTabs.home;
    mainTab.addListener(_onTabRequested);
    _notifications = context.read<NotificationService>();
    _notifications.tapped.addListener(_openTappedNotification);
    _watcher = ChallengeWatcher(
        context.read<ChallengeRepository>(), _notifications)
      ..start();
    // A notification may have started the app.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openTappedNotification());
  }

  @override
  void dispose() {
    mainTab.removeListener(_onTabRequested);
    _notifications.tapped.removeListener(_openTappedNotification);
    _watcher.dispose();
    super.dispose();
  }

  void _openTappedNotification() {
    final payload = _notifications.tapped.value;
    if (!mounted || payload == null) return;
    _notifications.tapped.value = null;
    openNotification(context, payload);
  }

  /// Voice commands and notifications switch tabs through [mainTab].
  void _onTabRequested() => _onTabSelected(mainTab.value);

  void _onTabSelected(int index) {
    mainTab.value = index;
    if (index == selectedIndex) return;

    setState(() {
      previousIndex = selectedIndex;
      selectedIndex = index;
    });

    // Leaderboard and Results are introduced on their first visit only.
    if ((index == MainTabs.leaderboard || index == MainTabs.results) &&
        _introShown.add(index)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showScreenIntro(index);
      });
    }
  }

  void _showScreenIntro(int index) {
    final isLeaderboard = index == MainTabs.leaderboard;

    showDialog<void>(
      context: context,
      builder: (_) => ScreenIntroDialog(
        title: isLeaderboard
            ? 'Welcome to Leaderboard!'
            : 'Welcome to Your Results!',
        description: isLeaderboard
            ? 'Meet the top players, compare scores, and see who is leading '
                  'the Quiz Arena. Keep playing to climb the rankings!'
            : 'Here you can review your previous games, check your scores, '
                  'and track your performance as you improve!',
        screenIcon: isLeaderboard ? Icons.emoji_events : Icons.bar_chart,
        accent: isLeaderboard ? context.colors.gold : context.scheme.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final wide = isWide(context);

    // +1 = new tab is to the right, -1 = new tab is to the left.
    final direction = selectedIndex >= previousIndex ? 1.0 : -1.0;

    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final isIncoming = child.key == ValueKey<int>(selectedIndex);

        final slide = Tween<Offset>(
          begin: Offset(isIncoming ? 0.12 * direction : -0.12 * direction, 0),
          end: Offset.zero,
        ).animate(animation);

        final scale = Tween<double>(begin: 0.97, end: 1.0).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(selectedIndex),
        child: screens[selectedIndex],
      ),
    );

    // Tablets and landscape phones get a side rail instead of a bottom bar.
    if (wide) {
      final tall = MediaQuery.sizeOf(context).height >= 500;
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              child: NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: _onTabSelected,
                labelType: tall
                    ? NavigationRailLabelType.all
                    : NavigationRailLabelType.none,
                backgroundColor: scheme.surface,
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.$1),
                      selectedIcon: Icon(d.$2),
                      label: Text(d.$3),
                    ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _onTabSelected,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.15),
        animationDuration: const Duration(milliseconds: 400),
        destinations: [
          for (final d in _destinations)
            _navDestination(icon: d.$1, selectedIcon: d.$2, label: d.$3),
        ],
      ),
    );
  }
  /// Nav destination whose selected icon "pops" with a small bounce.
  NavigationDestination _navDestination({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    return NavigationDestination(
      icon: Icon(icon),
      selectedIcon: TweenAnimationBuilder<double>(
        key: ValueKey('nav_$label$selectedIndex'),
        tween: Tween(begin: 0.6, end: 1.0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: Icon(selectedIcon),
      ),
      label: label,
    );
  }
}
