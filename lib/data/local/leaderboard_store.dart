import 'package:flutter/foundation.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';

class LeaderboardStore {
  /// Default name when nobody is logged in.
  static const String defaultPlayer = 'Huss';

  /// Name used for the logged-in player.
  static String currentPlayer = defaultPlayer;

  static final ValueNotifier<List<LeaderboardEntry>> entries =
  ValueNotifier<List<LeaderboardEntry>>([]);

  /// Adds points to a player's total (creates the player if new).
  static void addScore(String name, int score) {
    final list = [...entries.value];
    final i = list.indexWhere((e) => e.name == name);

    if (i == -1) {
      list.add(LeaderboardEntry(name: name, score: score));
    } else {
      final old = list[i];
      list[i] = LeaderboardEntry(
        name: name,
        score: old.score + score,
        games: old.games + 1,
      );
    }

    list.sort((a, b) => b.score.compareTo(a.score));
    entries.value = list;
  }
}
