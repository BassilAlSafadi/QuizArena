import 'package:flutter/material.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/views/leaderboard/leaderboard_ranking_screen.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<LeaderboardEntry>>(
        valueListenable: LeaderboardStore.entries,
        builder: (context, entries, _) {
          // Players exist -> animated leaderboard
          if (entries.isNotEmpty) return const LeaderboardRankingScreen();

          // Nobody has played yet -> your existing screen
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Leaderboard'),
              actions: const [ThemeToggleButton()],
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: const Icon(
                      Icons.emoji_events,
                      size: 85,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Leaderboard',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Top players and their scores will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        });
  }
}
