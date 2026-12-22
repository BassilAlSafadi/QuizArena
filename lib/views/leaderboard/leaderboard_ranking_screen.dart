import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';

/// Animated podium and list of one ranking (global or weekly).
class LeaderboardRankingView extends StatefulWidget {
  final List<LeaderboardEntry> ranking;
  const LeaderboardRankingView({super.key, required this.ranking});

  @override
  State<LeaderboardRankingView> createState() => _LeaderboardRankingViewState();
}

class _LeaderboardRankingViewState extends State<LeaderboardRankingView>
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

  Color _medalColor(int rank) => switch (rank) {
        0 => context.colors.gold,
        1 => context.colors.silver,
        _ => context.colors.bronze,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final onHero = context.colors.onHero;
    final entries = [...widget.ranking]
      ..sort((a, b) => b.score.compareTo(a.score));

    final rest = entries.length > 3 ? entries.sublist(3) : <LeaderboardEntry>[];

    // Podium order: 2nd, 1st, 3rd
    const podiumOrder = [1, 0, 2];
    const podiumHeights = {0: 130.0, 1: 100.0, 2: 80.0};

    return PageBody(
          children: [
            // ===== PODIUM =====
            Container(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s, AppSpacing.xl, AppSpacing.s, 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusL),
                gradient: context.colors.hero,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: podiumOrder.map((rank) {
                  if (rank >= entries.length) {
                    return const Expanded(child: SizedBox.shrink());
                  }

                  final e = entries[rank];
                  final anim = _interval(0.0 + rank * 0.12, 0.5 + rank * 0.12);
                  final color = _medalColor(rank);
                  final isMe = e.name == AppStorage.playerName;

                  return Expanded(
                    child: AnimatedBuilder(
                      animation: anim,
                      builder: (context, _) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (rank == 0)
                              Transform.scale(
                                scale: anim.value,
                                child: Icon(
                                  Icons.workspace_premium,
                                  color: context.colors.gold,
                                  size: AppSpacing.xxl,
                                ),
                              ),
                            Opacity(
                              opacity: anim.value,
                              child: CircleAvatar(
                                radius: rank == 0 ? 32 : 26,
                                backgroundColor: color,
                                child: Text(
                                  e.name.isEmpty
                                      ? '?'
                                      : e.name[0].toUpperCase(),
                                  style: context.text.titleLarge?.copyWith(color: onHero),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.titleSmall?.copyWith(color: onHero),
                            ),
                            Text(
                              '${(e.score * anim.value).round()} pts',
                              style: context.text.bodySmall?.copyWith(color: onHero),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: podiumHeights[rank]! * anim.value,
                              width: double.infinity,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.85),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                              ),
                              alignment: Alignment.topCenter,
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                '${rank + 1}',
                                style: context.text.headlineMedium?.copyWith(color: onHero),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            if (rest.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(
                'OTHER PLAYERS',
                style: context.text.labelMedium,
              ),
              const SizedBox(height: 14),
            ],

            // ===== RANKS 4+ (staggered) =====
            ...List.generate(rest.length, (i) {
              final e = rest[i];
              final rank = i + 4;
              final start = (0.4 + i * 0.07).clamp(0.0, 0.65);
              final end = (start + 0.35).clamp(0.0, 1.0);
              final anim = _interval(start, end);
              final isMe = e.name == AppStorage.playerName;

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
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isMe
                        ? scheme.primary.withValues(alpha: 0.12)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isMe ? scheme.primary : scheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '$rank',
                          style: context.text.titleMedium,
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.primary.withValues(alpha: 0.15),
                        child: Text(
                          e.name.isEmpty ? '?' : e.name[0].toUpperCase(),
                          style: context.text.titleSmall?.copyWith(color: scheme.primary),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              style: context.text.titleSmall,
                            ),
                            Text(
                              '${e.games} ${e.games == 1 ? 'game' : 'games'}',
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${e.score} pts',
                        style: context.text.titleSmall?.copyWith(color: scheme.primary),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
    );
  }
}
