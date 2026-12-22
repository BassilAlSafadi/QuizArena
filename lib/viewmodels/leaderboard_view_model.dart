import 'package:flutter/foundation.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';

/// Loads the global and weekly rankings.
class LeaderboardViewModel extends ChangeNotifier {
  final LeaderboardRepository _repository;
  LeaderboardViewModel(this._repository);

  Ranking? global;
  Ranking? weekly;
  bool _disposed = false;

  Future<void> load() async {
    final results = await Future.wait(
        [_repository.global(), _repository.weekly()]);
    if (_disposed) return;
    global = results[0];
    weekly = results[1];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
