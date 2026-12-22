import 'dart:math';

/// Scoring rules: every correct answer is worth [basePoints], plus a bonus for
/// answering quickly and a bonus for consecutive correct answers.
class Scoring {
  Scoring._();

  static const basePoints = 10;
  static const maxTimeBonus = 5;
  static const streakStep = 2;
  static const maxStreakBonus = 10;

  /// 0..[maxTimeBonus], proportional to the time that was left.
  static int timeBonus(int secondsLeft, int duration) => duration <= 0
      ? 0
      : (secondsLeft * maxTimeBonus ~/ duration).clamp(0, maxTimeBonus);

  /// [streak] counts the correct answers in a row, including this one.
  static int streakBonus(int streak) =>
      ((streak - 1) * streakStep).clamp(0, maxStreakBonus);

  static int points({
    required bool correct,
    required int secondsLeft,
    required int duration,
    required int streak,
  }) => correct
      ? basePoints + timeBonus(secondsLeft, duration) + streakBonus(streak)
      : 0;
}

/// 50/50 lifeline: the two wrong options to remove.
Set<int> fiftyFiftyRemoved(int correctIndex, Random random) {
  final wrong = [for (var i = 0; i < 4; i++) if (i != correctIndex) i]
    ..shuffle(random);
  return wrong.take(2).toSet();
}
