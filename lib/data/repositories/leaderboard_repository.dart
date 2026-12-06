import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';

/// Global / weekly leaderboards from Firestore.
class LeaderboardRepository {
  final FirestoreDataSource? Function() _remote;
  LeaderboardRepository(this._remote);

  /// Replaces the local leaderboard with the global one (best effort, offline = keep local).
  Future<void> refreshGlobal() async {
    final remote = FirebaseBootstrap.ready ? _remote() : null;
    if (remote == null) return;
    try {
      final entries = await remote.fetchGlobalLeaderboard();
      if (entries.isNotEmpty) LeaderboardStore.entries.value = entries;
    } catch (_) {
      // Offline or Firestore unavailable: keep what we have.
    }
  }

  Future<List<LeaderboardEntry>> weekly() async {
    final remote = FirebaseBootstrap.ready ? _remote() : null;
    if (remote == null) throw const NetworkException('Weekly leaderboard needs Firebase.');
    return remote.fetchWeeklyLeaderboard(DateTime.now());
  }
}
