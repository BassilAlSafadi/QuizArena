import 'package:flutter/material.dart';
import 'package:quiz_arena/views/game/game_tab_screen.dart';
import 'package:quiz_arena/views/home/home_screen.dart';
import 'package:quiz_arena/views/leaderboard/leaderboard_screen.dart';
import 'package:quiz_arena/views/results/results_screen.dart';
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
  ];

  void _onTabSelected(int index) {
    if (index == selectedIndex) return;

    setState(() {
      previousIndex = selectedIndex;
      selectedIndex = index;
    });

    // Leaderboard = 2, Results = 3. Introduce each on its first visit only.
    if ((index == 2 || index == 3) && _introShown.add(index)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showScreenIntro(index);
      });
    }
  }

  void _showScreenIntro(int index) {
    final isLeaderboard = index == 2;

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
        accent: isLeaderboard ? Colors.amber : Colors.deepPurpleAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // +1 = new tab is to the right, -1 = new tab is to the left.
    final direction = selectedIndex >= previousIndex ? 1.0 : -1.0;

    return Scaffold(
      body: AnimatedSwitcher(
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
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _onTabSelected,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.15),
        animationDuration: const Duration(milliseconds: 400),
        destinations: [
          _navDestination(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home,
            label: 'Home',
          ),
          _navDestination(
            icon: Icons.sports_esports_outlined,
            selectedIcon: Icons.sports_esports,
            label: 'Game',
          ),
          _navDestination(
            icon: Icons.emoji_events_outlined,
            selectedIcon: Icons.emoji_events,
            label: 'Leaderboard',
          ),
          _navDestination(
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart,
            label: 'Results',
          ),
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
