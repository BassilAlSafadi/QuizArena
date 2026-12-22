import 'package:flutter/foundation.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';

/// Day streak and daily-challenge state shown on the Home screen.
class HomeViewModel extends ChangeNotifier {
  final MatchRepository _matches;
  HomeViewModel(this._matches);

  int streak = 0;
  bool dailyDone = false;
  bool _disposed = false;

  Future<void> load() async {
    final now = DateTime.now();
    final s = await _matches.streak(now);
    final done = await _matches.playedDailyChallenge(now);
    if (_disposed) return;
    streak = s;
    dailyDone = done;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
