import 'package:flutter/material.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class LeaderboardRankingScreen extends StatefulWidget {
  const LeaderboardRankingScreen({super.key});

  @override
  State<LeaderboardRankingScreen> createState() => _LeaderboardRankingScreenState();
}

class _LeaderboardRankingScreenState extends State<LeaderboardRankingScreen>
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

  Color _medalColor(int rank) {
    switch (rank) {
      case 0:
        return Colors.amber;
      case 1:
        return const Color(0xFFB0B7C3);
      default:
        return const Color(0xFFCD7F32);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final entries = [...LeaderboardStore.entries.value]
      ..sort((a, b) => b.score.compareTo(a.score));

    final rest = entries.length > 3 ? entries.sublist(3) : <LeaderboardEntry>[];

    // Podium order: 2nd, 1st, 3rd
    const podiumOrder = [1, 0, 2];
    const podiumHeights = {0: 130.0, 1: 100.0, 2: 80.0};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ===== PODIUM =====
            Container(
              padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF7028E4), Color(0xFF3F1D8B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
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
                  final isMe = e.name == LeaderboardStore.currentPlayer;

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
                                child: const Icon(
                                  Icons.workspace_premium,
                                  color: Colors.amber,
                                  size: 30,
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
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${(e.score * anim.value).round()} pts',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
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
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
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
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.3,
                  fontSize: 13,
                ),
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
              final isMe = e.name == LeaderboardStore.currentPlayer;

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
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.primary.withValues(alpha: 0.15),
                        child: Text(
                          e.name.isEmpty ? '?' : e.name[0].toUpperCase(),
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${e.games} ${e.games == 1 ? 'game' : 'games'}',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${e.score} pts',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.bold,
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
}
