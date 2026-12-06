import 'package:flutter/material.dart';
import 'package:quiz_arena/data/local/results_store.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/views/results/results_history_screen.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<GameResult>>(
        valueListenable: ResultsStore.results,
        builder: (context, results, _) {
          if (results.isNotEmpty) return const ResultsHistoryScreen();

          // Users without results -> your existing screen
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Results'),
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
                    child: Icon(
                      Icons.analytics_outlined,
                      size: 85,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your Results',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your previous games and scores will appear here.',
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
