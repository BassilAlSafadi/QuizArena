class LeaderboardEntry {
  final String name;
  final int score;
  final int games;

  const LeaderboardEntry({
    required this.name,
    required this.score,
    this.games = 1,
  });

  // NEW: JSON conversion so the leaderboard can be saved on the device.
  Map<String, dynamic> toJson() =>
      {'name': name, 'score': score, 'games': games};

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
    name: j['name'],
    score: j['score'],
    games: j['games'] ?? 1,
  );
}
