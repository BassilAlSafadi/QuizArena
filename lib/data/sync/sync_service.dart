import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:quiz_arena/core/network/connectivity_service.dart';
import 'package:quiz_arena/data/local/database/pending_changes_dao.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Offline-first sync. Changes are written to the SQLite `pending_changes`
/// queue first; this service uploads them when a connection is available
/// (at start-up, when connectivity returns, and right after queuing).
/// Each change has a device-generated UUID that is also the Firestore id, so
/// an upload retried after a lost connection is never counted twice.
class SyncService implements SyncTrigger {
  static const typeScore = 'score';
  static const typeProfile = 'profile';

  final PendingChangesDao _queue;
  final FirestoreDataSource? Function() _remote;
  final ConnectivityService _connectivity;
  final LeaderboardRepository _leaderboard;
  final Uuid _uuid = const Uuid();

  final ValueNotifier<int> pendingCount = ValueNotifier(0);
  StreamSubscription<bool>? _sub;
  bool _running = false;

  SyncService(this._queue, this._remote, this._connectivity, this._leaderboard);

  /// Starts listening for connectivity changes and syncs once.
  Future<void> start() async {
    pendingCount.value = await _queue.count();
    _sub ??= _connectivity.onChanged.listen((online) {
      if (online) syncNow();
    });
    unawaited(syncNow());
  }

  void dispose() => _sub?.cancel();

  @override
  Future<void> queueProfile({required String uid, required String name, required String email}) async {
    await _queue.enqueue(_uuid.v4(), typeProfile, {'uid': uid, 'name': name, 'email': email});
    await _afterEnqueue();
  }

  @override
  Future<void> queueScore({
    required String uid,
    required String name,
    required int score,
    required Map<String, dynamic> details,
  }) async {
    await _queue.enqueue(_uuid.v4(), typeScore, {
      'uid': uid,
      'name': name,
      'score': score,
      'details': details,
      'playedAt': DateTime.now().toIso8601String(),
    });
    await _afterEnqueue();
  }

  Future<void> _afterEnqueue() async {
    pendingCount.value = await _queue.count();
    unawaited(syncNow());
  }

  /// Uploads everything in the queue. Stops at the first network failure.
  Future<void> syncNow() async {
    final remote = FirebaseBootstrap.ready ? _remote() : null;
    if (_running || remote == null || !await _connectivity.isOnline()) return;
    _running = true;
    try {
      for (final change in await _queue.all()) {
        try {
          await _upload(remote, change);
          await _queue.remove(change.id);
        } catch (e) {
          await _queue.markFailed(change.id, e.toString());
          debugPrint('Sync failed for ${change.type}: $e');
          if (!await _connectivity.isOnline()) break;
        }
      }
      pendingCount.value = await _queue.count();
      await _leaderboard.refreshGlobal();
    } finally {
      _running = false;
    }
  }

  Future<void> _upload(FirestoreDataSource remote, PendingChange c) {
    final p = c.payload;
    switch (c.type) {
      case typeScore:
        return remote.submitScore(
          eventId: c.id,
          uid: p['uid'] as String,
          name: p['name'] as String,
          score: p['score'] as int,
          details: Map<String, dynamic>.from(p['details'] as Map),
          playedAt: DateTime.parse(p['playedAt'] as String),
        );
      case typeProfile:
        return remote.upsertProfile(
            uid: p['uid'] as String, name: p['name'] as String, email: p['email'] as String);
      default:
        throw StateError('Unknown change type ${c.type}');
    }
  }
}
