import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/viewmodels/match_history_view_model.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';

/// Summary card and animated list of the played games.
class ResultsHistoryView extends StatefulWidget {
  final MatchHistoryViewModel history;
  final void Function(MatchRecord match) onOpen;

  const ResultsHistoryView({super.key, required this.history, required this.onOpen});

  @override
  State<ResultsHistoryView> createState() => _ResultsHistoryViewState();
}

class _ResultsHistoryViewState extends State<ResultsHistoryView>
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

  Color _difficultyColor(String d) => switch (d) {
        'Easy' => context.colors.success,
        'Hard' => context.colors.danger,
        _ => context.colors.warning,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final onHero = context.colors.onHero;
    final results = widget.history.matches;

    final totalScore = widget.history.stats['score']!.toInt();
    final bestScore = widget.history.bestScore;
    final avgAccuracy = widget.history.stats['accuracy']!.toDouble();

    final headerAnim = _interval(0.0, 0.4);

    return PageBody(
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
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusL),
                  gradient: context.colors.hero,
                ),
                child: Column(
                  children: [
                    Icon(Icons.emoji_events_rounded,
                        color: context.colors.gold, size: AppSpacing.xxl * 1.5),
                    const SizedBox(height: AppSpacing.xs),
                    Text('TOTAL SCORE',
                        style: context.text.labelLarge?.copyWith(color: onHero)),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final v = Curves.easeOut
                            .transform((_controller.value / 0.6).clamp(0, 1));
                        return Text(
                          '${(totalScore * v).round()}',
                          style: context.text.displaySmall?.copyWith(color: onHero),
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
            Text('GAME HISTORY', style: context.text.labelMedium),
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
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusM),
                    onTap: () => widget.onOpen(r),
                    child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.m),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: color.withValues(alpha: 0.15),
                            child: Text(
                              '${(r.accuracy * 100).round()}%',
                              style: context.text.labelLarge?.copyWith(color: color),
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
                                  style: context.text.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${r.playerName} • ${r.difficulty} • ${r.correct}/${r.total} correct • '
                                      '${r.playedAt.day}/${r.playedAt.month}/${r.playedAt.year}',
                                  style: context.text.bodySmall,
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
                              style: context.text.labelLarge?.copyWith(color: scheme.primary),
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
                  ),
                ),
              );
            }),
          ],
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: context.text.titleLarge?.copyWith(color: context.colors.onHero),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: context.text.bodySmall?.copyWith(color: context.colors.onHero),
          ),
        ],
      ),
    );
  }
}
