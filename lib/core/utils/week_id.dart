/// ISO-8601 week id such as `2026-W49`, used for the weekly leaderboard.
String weekId(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  // Thursday of this week decides the ISO year.
  final thursday = d.add(Duration(days: 4 - (d.weekday)));
  final firstJan = DateTime.utc(thursday.year, 1, 1);
  final week = ((thursday.difference(firstJan).inDays) / 7).floor() + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}
