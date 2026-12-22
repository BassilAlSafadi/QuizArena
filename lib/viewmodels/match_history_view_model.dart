import 'package:flutter/foundation.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';

/// Match history and profile statistics read from SQLite.
class MatchHistoryViewModel extends ChangeNotifier {
  final MatchRepository _repository;
  MatchHistoryViewModel(this._repository);

  List<MatchRecord> matches = const [];
  Map<String, num> stats = const {'games': 0, 'score': 0, 'accuracy': 0.0};
  bool isLoading = false;
  bool _disposed = false;

  Future<void> load() async {
    isLoading = true;
    _notify();
    try {
      matches = await _repository.history();
      stats = await _repository.stats();
    } finally {
      isLoading = false;
      _notify();
    }
  }

  int get bestScore =>
      matches.fold(0, (best, m) => m.score > best ? m.score : best);

  /// Accuracy of the last [count] games, oldest first (for the chart).
  List<double> recentAccuracy([int count = 10]) =>
      [for (final m in matches.take(count)) m.accuracy].reversed.toList();

  /// Share of correct answers per category.
  Map<String, double> accuracyByCategory() {
    final correct = <String, int>{};
    final total = <String, int>{};
    for (final m in matches) {
      correct[m.category] = (correct[m.category] ?? 0) + m.correct;
      total[m.category] = (total[m.category] ?? 0) + m.total;
    }
    return {
      for (final c in total.keys)
        c: total[c] == 0 ? 0 : correct[c]! / total[c]!,
    };
  }

  Future<List<MatchAnswer>> answersOf(MatchRecord m) => _repository.answers(m.id);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
