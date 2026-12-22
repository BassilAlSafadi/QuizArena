import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:quiz_arena/core/network/connectivity_service.dart';
import 'package:quiz_arena/data/local/database/pending_changes_dao.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Offline-first sync. Changes are written to SQLite first: profile updates in
/// `pending_changes`, finished games in `pending_scores`. This service uploads
/// them when a connection is available (at start-up, when connectivity
/// returns, and right after queuing).
/// Each item has a device-generated UUID that is also the Firestore id, so
/// an upload retried after a lost connection is never counted twice.
class SyncService implements SyncTrigger {
  static const typeProfile = 'profile';
  static const typeAttempt = 'attempt';

  final PendingChangesDao _queue;
  final PendingScoresDao _scores;
  final FirestoreDataSource? Function() _remote;
  final ConnectivityService _connectivity;
  final Uuid _uuid = const Uuid();

  final ValueNotifier<int> pendingCount = ValueNotifier(0);
  StreamSubscription<bool>? _sub;
  bool _running = false;

  SyncService(this._queue, this._scores, this._remote, this._connectivity);

  /// Starts listening for connectivity changes and syncs once.
  Future<void> start() async {
    pendingCount.value = await _total();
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
  Future<void> requestSync() => _afterEnqueue();

  /// A friend-challenge result that could not be uploaded right away.
  Future<void> queueAttempt(Map<String, dynamic> attempt) async {
    await _queue.enqueue(_uuid.v4(), typeAttempt, attempt);
    await _afterEnqueue();
  }

  Future<int> _total() async => await _queue.count() + await _scores.count();

  Future<void> _afterEnqueue() async {
    pendingCount.value = await _total();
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
      for (final s in await _scores.all()) {
        try {
          await remote.submitScore(
            eventId: s.matchId,
            uid: s.playerId,
            name: s.playerName,
            score: s.score,
            details: s.details,
            playedAt: s.playedAt,
          );
          await _scores.complete(s.matchId);
        } catch (e) {
          await _scores.markFailed(s.matchId, e.toString());
          debugPrint('Score sync failed for ${s.matchId}: $e');
          if (!await _connectivity.isOnline()) break;
        }
      }
      pendingCount.value = await _total();
    } finally {
      _running = false;
    }
  }

  Future<void> _upload(FirestoreDataSource remote, PendingChange c) {
    final p = c.payload;
    switch (c.type) {
      case typeProfile:
        return remote.upsertProfile(
            uid: p['uid'] as String, name: p['name'] as String);
      case typeAttempt:
        // Returns false if an attempt already exists: the first one counts.
        return remote.submitChallengeAttempt(
            challengeId: p['challengeId'] as String,
            uid: p['uid'] as String,
            name: p['name'] as String,
            score: p['score'] as int);
      default:
        throw StateError('Unknown change type ${c.type}');
    }
  }
}
