/// What repositories need from the sync layer (keeps them decoupled from
/// the concrete SyncService, which also makes them easy to test).
abstract class SyncTrigger {
  /// Queue a profile upsert (offline-safe).
  Future<void> queueProfile({required String uid, required String name, required String email});

  /// Something was added to the local upload queues (e.g. a finished game in
  /// `pending_scores`): refresh the counter and upload when online.
  Future<void> requestSync();
}
