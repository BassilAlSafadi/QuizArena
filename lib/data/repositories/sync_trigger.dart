/// What repositories need from the sync layer (keeps them decoupled from
/// the concrete SyncService, which also makes them easy to test).
abstract class SyncTrigger {
  /// Queue a profile upsert (offline-safe).
  Future<void> queueProfile({required String uid, required String name, required String email});

  /// Queue a finished game for the leaderboards (offline-safe).
  Future<void> queueScore({
    required String uid,
    required String name,
    required int score,
    required Map<String, dynamic> details,
  });
}
