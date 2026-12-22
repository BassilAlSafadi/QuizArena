import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/game/challenge_outcome.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/viewmodels/quiz_game_view_model.dart';

/// Stores a finished game and, for friend challenges, sends it online.
class QuizResultViewModel extends ChangeNotifier {
  final MatchRepository _matches;

  /// Only needed for challenge games.
  final ChallengeRepository? _challenges;

  QuizResultViewModel(this._matches, [this._challenges]);

  /// Shown under the score (challenge sent, won / lost, errors).
  String? status;
  bool _disposed = false;

  Future<void> save(QuizGameViewModel game, QuizSetup setup, String accountName) async {
    var outcome = SaveOutcome.saved;
    for (final player in game.players) {
      final result = GameResult(
        mode: setup.mode,
        category: setup.category,
        difficulty: setup.difficulty,
        score: player.score,
        correct: player.correct,
        total: player.answers.length,
        date: DateTime.now(),
      );
      // Match + answers + upload queue are saved in SQLite in one transaction;
      // the SyncService uploads the score when online.
      outcome = await _matches.saveGame(
        result,
        game.isPassAndPlay ? player.name : accountName,
        List.of(player.answers),
        challengeId: setup.answering?.id,
        localPlayer: game.isPassAndPlay,
      );
    }
    await _finishChallenge(game.players.first.score, setup, accountName, game, outcome);
  }

  Future<void> _finishChallenge(int score, QuizSetup setup, String name,
      QuizGameViewModel game, SaveOutcome saved) async {
    final challenges = _challenges;
    if (challenges == null) return;
    try {
      final friend = setup.friend;
      final answering = setup.answering;
      if (friend != null) {
        _set('Sending the challenge to ${friend.nickname}...');
        await challenges.createChallenge(
          creatorName: name,
          category: setup.category,
          difficulty: setup.difficulty,
          questions: game.questions,
          toUid: friend.uid,
          toName: friend.nickname,
          creatorScore: score,
        );
        _set('Challenge sent to ${friend.nickname}');
      } else if (answering != null) {
        final accepted = saved != SaveOutcome.challengeAlreadyPlayed &&
            await challenges.submitAttempt(
                challengeId: answering.id, name: name, score: score);
        if (!accepted) {
          _set('You already played this challenge: your first attempt counts.');
          return;
        }
        final theirs = answering.creatorScore;
        _set(switch (compareChallenge(score, theirs)) {
          ChallengeOutcome.won => 'You won! $score vs $theirs',
          ChallengeOutcome.lost => '${answering.creatorName} won: $theirs vs $score',
          ChallengeOutcome.draw => 'Draw: $score vs $theirs',
          ChallengeOutcome.waiting => 'Your score was sent to ${answering.creatorName}',
        });
      }
    } on AppException catch (e) {
      _set(e.message);
    } catch (_) {
      _set('Could not reach the server. Check your connection.');
    }
  }

  void _set(String message) {
    status = message;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
