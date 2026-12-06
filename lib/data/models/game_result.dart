class GameResult {
  final String mode;
  final String category;
  final String difficulty;
  final int score;
  final int correct;
  final int total;
  final DateTime date;

  const GameResult({
    required this.mode,
    required this.category,
    required this.difficulty,
    required this.score,
    required this.correct,
    required this.total,
    required this.date,
  });

  double get accuracy => total == 0 ? 0 : correct / total;

  // NEW: JSON conversion so results can be saved on the device.
  Map<String, dynamic> toJson() => {
    'mode': mode,
    'category': category,
    'difficulty': difficulty,
    'score': score,
    'correct': correct,
    'total': total,
    'date': date.toIso8601String(),
  };

  factory GameResult.fromJson(Map<String, dynamic> j) => GameResult(
    mode: j['mode'],
    category: j['category'],
    difficulty: j['difficulty'],
    score: j['score'],
    correct: j['correct'],
    total: j['total'],
    date: DateTime.parse(j['date']),
  );
}
