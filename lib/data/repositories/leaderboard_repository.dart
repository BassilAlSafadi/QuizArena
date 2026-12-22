import 'package:quiz_arena/core/utils/week_id.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';

/// One leaderboard and where it came from.
class Ranking {
  final List<LeaderboardEntry> entries;

  /// False when the entries come from the games stored on this device.
  final bool online;
  const Ranking(this.entries, {required this.online});
}

/// Global / weekly leaderboards from Firestore, falling back to the local
/// match history when offline.
class LeaderboardRepository {
  final FirestoreDataSource? Function() _remote;
  final MatchesDao? _matches;
  LeaderboardRepository(this._remote, [this._matches]);

  Future<Ranking> global() =>
      _load((r) => r.fetchGlobalLeaderboard(), weekId: null);

  Future<Ranking> weekly({DateTime? now}) {
    final date = now ?? DateTime.now();
    return _load((r) => r.fetchWeeklyLeaderboard(date), weekId: weekId(date));
  }

  Future<Ranking> _load(
    Future<List<LeaderboardEntry>> Function(FirestoreDataSource) fetch, {
    required String? weekId,
  }) async {
    final remote = FirebaseBootstrap.ready ? _remote() : null;
    if (remote != null) {
      try {
        final entries = await fetch(remote);
        if (entries.isNotEmpty) return Ranking(entries, online: true);
      } catch (_) {
        // Offline or Firestore unavailable: use the local games.
      }
    }
    final rows = await _matches?.ranking(weekId: weekId) ?? const [];
    return Ranking([
      for (final r in rows)
        LeaderboardEntry(name: r.name, score: r.score, games: r.games),
    ], online: false);
  }
}
