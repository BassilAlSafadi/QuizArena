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

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      matches = await _repository.history();
      stats = await _repository.stats();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<List<MatchAnswer>> answersOf(MatchRecord m) => _repository.answers(m.id);
}
