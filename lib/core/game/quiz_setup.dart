/// Everything chosen before a quiz starts.
class QuizSetup {
  static const solo = 'Solo';
  static const passAndPlay = 'Pass & Play';
  static const challenge = 'Challenge a Friend';
  static const daily = 'Daily Challenge';
  static const customPack = 'Custom Pack';

  final String mode;
  final String category;
  final String difficulty;

  /// Pass & Play participants; empty for single-player modes.
  final List<String> playerNames;

  /// Friend who will receive the challenge after this game.
  final ({String uid, String nickname})? friend;

  /// The received challenge being answered.
  final ({String id, String creatorName, int? creatorScore})? answering;

  const QuizSetup({
    this.mode = solo,
    this.category = 'General',
    this.difficulty = 'Medium',
    this.playerNames = const [],
    this.friend,
    this.answering,
  });
}
