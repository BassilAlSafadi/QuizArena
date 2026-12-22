/// Result of a friend challenge from one player's point of view.
enum ChallengeOutcome { waiting, won, lost, draw }

/// Higher score wins; equal scores are a draw. [theirs] / [mine] are null until
/// that player has finished.
ChallengeOutcome compareChallenge(int? mine, int? theirs) {
  if (mine == null || theirs == null) return ChallengeOutcome.waiting;
  if (mine > theirs) return ChallengeOutcome.won;
  if (mine < theirs) return ChallengeOutcome.lost;
  return ChallengeOutcome.draw;
}
