import 'package:flutter/foundation.dart';
import 'package:quiz_arena/data/models/game_result.dart';

class ResultsStore {
  static final ValueNotifier<List<GameResult>> results =
  ValueNotifier<List<GameResult>>([]);

  static void add(GameResult r) => results.value = [r, ...results.value];
}
