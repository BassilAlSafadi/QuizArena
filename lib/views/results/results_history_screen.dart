import 'package:flutter/material.dart';
import 'package:quiz_arena/data/local/results_store.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class ResultsHistoryScreen extends StatefulWidget {
  const ResultsHistoryScreen({super.key});

  @override
  State<ResultsHistoryScreen> createState() => _ResultsHistoryScreenState();
}

class _ResultsHistoryScreenState extends State<ResultsHistoryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  Color _difficultyColor(String d) {
    switch (d) {
      case 'Easy':
        return Colors.green;
      case 'Hard':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final results = ResultsStore.results.value;

    final totalScore = results.fold<int>(0, (s, r) => s + r.score);
    final bestScore =
    results.map((r) => r.score).reduce((a, b) => a > b ? a : b);
    final avgAccuracy =
        results.fold<double>(0, (s, r) => s + r.accuracy) / results.length;

    final headerAnim = _interval(0.0, 0.4);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ===== SUMMARY CARD =====
            AnimatedBuilder(
              animation: headerAnim,
              builder: (context, child) => Opacity(
                opacity: headerAnim.value,
                child: Transform.translate(
                  offset: Offset(0, 30 * (1 - headerAnim.value)),
                  child: child,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7028E4), Color(0xFF3F1D8B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        color: Colors.amber, size: 48),
                    const SizedBox(height: 10),
                    const Text(
                      'TOTAL SCORE',
                      style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 1.5,
                        fontSize: 12,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final v = Curves.easeOut
                            .transform((_controller.value / 0.6).clamp(0, 1));
                        return Text(
                          '${(totalScore * v).round()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _statBox('Games', '${results.length}'),
                        _statBox('Best', '$bestScore'),
                        _statBox('Accuracy',
                            '${(avgAccuracy * 100).round()}%'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),
            Text(
              'GAME HISTORY',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),

            // ===== HISTORY LIST (staggered) =====
            ...List.generate(results.length, (i) {
              final r = results[i];
              final start = (0.25 + i * 0.08).clamp(0.0, 0.65);
              final end = (start + 0.35).clamp(0.0, 1.0);
              final anim = _interval(start, end);
              final color = _difficultyColor(r.difficulty);

              return AnimatedBuilder(
                animation: anim,
                builder: (context, child) => Opacity(
                  opacity: anim.value,
                  child: Transform.translate(
                    offset: Offset(40 * (1 - anim.value), 0),
                    child: child,
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: color.withValues(alpha: 0.15),
                            child: Text(
                              '${(r.accuracy * 100).round()}%',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r.category} • ${r.mode}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${r.difficulty} • ${r.correct}/${r.total} correct • '
                                      '${r.date.day}/${r.date.month}/${r.date.year}',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${r.score} pts',
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: r.accuracy * anim.value,
                          minHeight: 7,
                          backgroundColor: scheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
