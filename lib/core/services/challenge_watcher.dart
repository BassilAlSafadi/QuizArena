import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';

/// Raises the "friend sent a challenge" and "result ready" notifications.
///
/// The free Firebase plan has no Cloud Functions, so there is no server push:
/// the app checks Firestore when it opens, when it returns to the foreground
/// and every minute while it is open.
class ChallengeWatcher with WidgetsBindingObserver {
  final ChallengeRepository _challenges;
  final NotificationService _notifications;
  Timer? _timer;
  bool _checking = false;

  ChallengeWatcher(this._challenges, this._notifications);

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
    check();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  Future<void> check() async {
    if (_checking || !_challenges.isAvailable) return;
    _checking = true;
    try {
      final shown = AppStorage.notifiedChallenges;
      for (final c in await _challenges.challenges(sent: false)) {
        if (c.opponentScore == null && shown.add('new:${c.id}')) {
          await _notifications.showChallengeReceived(c.creatorName);
        }
      }
      for (final c in await _challenges.challenges(sent: true)) {
        if (c.opponentScore != null && shown.add('result:${c.id}')) {
          await _notifications.showChallengeResult(c.opponentName);
        }
      }
      await AppStorage.setNotifiedChallenges(shown);
    } catch (_) {
      // Offline or not allowed: try again at the next check.
    } finally {
      _checking = false;
    }
  }
}
