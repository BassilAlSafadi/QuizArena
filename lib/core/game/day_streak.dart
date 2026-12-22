/// Number of consecutive calendar days with at least one game, ending today.
/// A streak that ended yesterday is still alive until today is over.
int currentStreak(Iterable<DateTime> playedAt, DateTime now) {
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final days = playedAt.map(day).toSet();
  var cursor = day(now);
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}
