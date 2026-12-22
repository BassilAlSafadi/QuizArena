import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';

/// Choices of the Game Setup screen and their validation.
class GameSetupViewModel extends ChangeNotifier {
  static const difficulties = ['Easy', 'Medium', 'Hard'];
  static const counts = [5, 10, 15, 20, 25, 30, 40, 50];
  static const maxPlayers = 4;

  final CategoryRepository _categories;
  GameSetupViewModel(this._categories);

  List<String> categories = const [];
  String? category;
  String difficulty = 'Medium';
  int count = 10;
  bool isLoading = true;
  bool _disposed = false;

  Future<void> load() async {
    try {
      categories = [for (final c in await _categories.load()) c.name];
    } catch (_) {
      categories = [for (final c in CategoryRepository.builtIn) c.name];
    }
    category = categories.isNotEmpty ? categories.first : null;
    isLoading = false;
    _notify();
  }

  void selectCategory(String? value) {
    category = value;
    _notify();
  }

  void selectDifficulty(String value) {
    difficulty = value;
    _notify();
  }

  void selectCount(int value) {
    count = value;
    _notify();
  }

  /// Why the game cannot start, or null. [playerNames] is null unless the mode
  /// is Pass & Play.
  String? error({List<String>? playerNames}) {
    if (category == null) return 'Please select a category';
    return questionCountError(count) ??
        (playerNames == null ? null : passAndPlayNamesError(playerNames));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
