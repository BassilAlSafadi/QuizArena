/// Difficulty ramp for a quiz: question 1 is the easiest and every later
/// question is the same or harder. The selected difficulty decides the range:
/// Easy 1->3, Medium 2->4, Hard 3->5 (1 very easy ... 5 expert).
class DifficultyPlan {
  DifficultyPlan._();

  static const Map<String, (int, int)> _ranges = {
    'Easy': (1, 3),
    'Medium': (2, 4),
    'Hard': (3, 5),
  };

  static const Map<int, String> labels = {
    1: 'very easy',
    2: 'easy',
    3: 'medium',
    4: 'hard',
    5: 'expert',
  };

  /// Level (1-5) of every question, non-decreasing.
  static List<int> levels({required String difficulty, required int count}) {
    final (start, end) = _ranges[difficulty] ?? _ranges['Medium']!;
    if (count <= 1) return List.filled(count < 0 ? 0 : count, start);
    return [
      for (var i = 0; i < count; i++)
        (start + (end - start) * i / (count - 1)).round(),
    ];
  }

  /// Open Trivia DB only knows easy / medium / hard.
  static String triviaBucket(int level) =>
      level <= 2 ? 'easy' : (level == 3 ? 'medium' : 'hard');
}
