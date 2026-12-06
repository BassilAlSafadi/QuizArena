/// One answered question of a finished game.
class MatchAnswer {
  final String question;
  final String? chosenAnswer; // null = skipped or timed out
  final String correctAnswer;
  final bool isCorrect;
  final int timeTakenMs;

  const MatchAnswer({
    required this.question,
    required this.chosenAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.timeTakenMs,
  });

  Map<String, Object?> toRow(String matchId, int position) => {
        'match_id': matchId,
        'position': position,
        'question': question,
        'chosen_answer': chosenAnswer,
        'correct_answer': correctAnswer,
        'is_correct': isCorrect ? 1 : 0,
        'time_taken_ms': timeTakenMs,
      };

  factory MatchAnswer.fromRow(Map<String, Object?> r) => MatchAnswer(
        question: r['question'] as String,
        chosenAnswer: r['chosen_answer'] as String?,
        correctAnswer: r['correct_answer'] as String,
        isCorrect: (r['is_correct'] as int) == 1,
        timeTakenMs: r['time_taken_ms'] as int,
      );
}

/// A finished game of one player, as stored in the `matches` table.
class MatchRecord {
  final String id;
  final String? playerId;
  final String playerName;
  final String mode;
  final String category;
  final String difficulty;
  final int score;
  final int correct;
  final int total;
  final String weekId;
  final String? challengeId;
  final DateTime playedAt;
  final bool synced;

  const MatchRecord({
    required this.id,
    required this.playerId,
    required this.playerName,
    required this.mode,
    required this.category,
    required this.difficulty,
    required this.score,
    required this.correct,
    required this.total,
    required this.weekId,
    required this.playedAt,
    this.challengeId,
    this.synced = false,
  });

  double get accuracy => total == 0 ? 0 : correct / total;

  Map<String, Object?> toRow() => {
        'id': id,
        'player_id': playerId,
        'player_name': playerName,
        'mode': mode,
        'category': category,
        'difficulty': difficulty,
        'score': score,
        'correct': correct,
        'total': total,
        'week_id': weekId,
        'challenge_id': challengeId,
        'played_at': playedAt.millisecondsSinceEpoch,
        'synced': synced ? 1 : 0,
      };

  factory MatchRecord.fromRow(Map<String, Object?> r) => MatchRecord(
        id: r['id'] as String,
        playerId: r['player_id'] as String?,
        playerName: r['player_name'] as String,
        mode: r['mode'] as String,
        category: r['category'] as String,
        difficulty: r['difficulty'] as String,
        score: r['score'] as int,
        correct: r['correct'] as int,
        total: r['total'] as int,
        weekId: r['week_id'] as String,
        challengeId: r['challenge_id'] as String?,
        playedAt: DateTime.fromMillisecondsSinceEpoch(r['played_at'] as int),
        synced: (r['synced'] as int) == 1,
      );
}

/// Result of trying to save a match.
enum SaveOutcome {
  saved,

  /// Same match id already stored (a retried save): nothing was added.
  duplicate,

  /// The player already completed this challenge: the first attempt stays.
  challengeAlreadyPlayed,
}
