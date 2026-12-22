import 'package:quiz_arena/core/game/challenge_outcome.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

/// A friend challenge as shown in the sent / received lists.
class Challenge {
  final String id;
  final String creatorName;
  final String opponentName;
  final String category;
  final String difficulty;
  final List<QuizQuestion> questions;
  final int? creatorScore;

  /// Null until the invited friend has played.
  final int? opponentScore;
  final DateTime? createdAt;

  /// True when the signed-in player created it.
  final bool sent;

  const Challenge({
    required this.id,
    required this.creatorName,
    required this.opponentName,
    required this.category,
    required this.difficulty,
    required this.questions,
    required this.sent,
    this.creatorScore,
    this.opponentScore,
    this.createdAt,
  });

  int? get myScore => sent ? creatorScore : opponentScore;
  int? get theirScore => sent ? opponentScore : creatorScore;
  String get otherName => sent ? opponentName : creatorName;
  ChallengeOutcome get outcome => compareChallenge(myScore, theirScore);

  factory Challenge.fromMap(
    Map<String, dynamic> data, {
    required bool sent,
    int? opponentScore,
    DateTime? createdAt,
  }) => Challenge(
    id: data['id'] as String,
    creatorName: (data['creatorName'] ?? 'Player').toString(),
    opponentName: (data['toName'] ?? 'Friend').toString(),
    category: (data['category'] ?? 'General Knowledge').toString(),
    difficulty: (data['difficulty'] ?? 'Medium').toString(),
    questions: [
      for (final q in (data['questions'] as List? ?? const []))
        QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ],
    creatorScore: data['creatorScore'] as int?,
    opponentScore: opponentScore,
    createdAt: createdAt,
    sent: sent,
  );
}
