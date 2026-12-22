import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/challenge_outcome.dart';
import 'package:quiz_arena/core/game/day_streak.dart';
import 'package:quiz_arena/core/game/scoring.dart';
import 'package:quiz_arena/core/utils/voice_command_parser.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/viewmodels/quiz_game_view_model.dart';

List<QuizQuestion> quiz(int n) => [
  for (var i = 0; i < n; i++)
    QuizQuestion(
      question: 'Q$i',
      options: ['right $i', 'a$i', 'b$i', 'c$i'],
      correctAnswerIndex: 0,
    ),
];

/// A game whose clock only moves when the test calls tick().
QuizGameViewModel newGame({int questions = 3, List<String> players = const ['Nora']}) =>
    QuizGameViewModel(
      questions: quiz(questions),
      playerNames: players,
      feedbackDelay: const Duration(days: 1),
      random: Random(1),
      now: () => DateTime(2026, 12, 13, 12),
    );

void main() {
  group('Scoring', () {
    int points(int secondsLeft, int streak, {bool correct = true}) =>
        Scoring.points(
          correct: correct,
          secondsLeft: secondsLeft,
          duration: 20,
          streak: streak,
        );

    test('a wrong answer scores nothing', () {
      expect(points(20, 5, correct: false), 0);
    });

    test('faster answers earn a bigger time bonus', () {
      expect(points(20, 1), 15);
      expect(points(10, 1), 12);
      expect(points(0, 1), 10);
    });

    test('consecutive correct answers add a capped streak bonus', () {
      expect(points(0, 2), 12);
      expect(points(0, 3), 14);
      expect(points(0, 20), 20);
    });
  });

  group('50/50 lifeline', () {
    test('removes exactly two wrong options', () {
      for (var seed = 0; seed < 20; seed++) {
        for (var correct = 0; correct < 4; correct++) {
          final removed = fiftyFiftyRemoved(correct, Random(seed));
          expect(removed, hasLength(2));
          expect(removed, isNot(contains(correct)));
        }
      }
    });

    test('can be used once per player and blocks the removed options', () {
      final game = newGame()..start();
      game.useFiftyFifty();
      final removed = game.hiddenOptions;

      expect(removed, hasLength(2));
      expect(game.select(removed.first), isFalse);
      game.useFiftyFifty();
      expect(game.hiddenOptions, removed);
      game.dispose();
    });
  });

  group('Game states', () {
    test('goes from setup to playing to finished', () {
      final game = newGame(questions: 2);
      var finished = 0;
      game.onFinished = () => finished++;
      expect(game.phase, GamePhase.setup);

      game.start();
      expect(game.phase, GamePhase.playing);
      game.select(0);
      game.next();
      expect(game.index, 1);
      game.select(0);
      game.next();

      expect(game.phase, GamePhase.finished);
      expect(finished, 1);
      expect(game.players.single.correct, 2);
      expect(game.players.single.score, 15 + 17);
      expect(game.players.single.answers, hasLength(2));
      game.dispose();
    });

    test('running out of time counts as a wrong answer', () {
      final game = newGame()..start();
      for (var second = 0; second <= QuizGameViewModel.questionDuration; second++) {
        game.tick();
      }
      expect(game.selected, -1);
      expect(game.player.score, 0);
      expect(game.player.answers.single.chosenAnswer, isNull);
      expect(game.player.answers.single.timeTakenMs, 20000);
      game.dispose();
    });

    test('skip moves on once and keeps the streak', () {
      final game = newGame()..start();
      game.select(0);
      game.next();
      game.skip();
      expect(game.index, 2);
      expect(game.player.streak, 1);
      game.skip();
      expect(game.index, 2);
      game.dispose();
    });

    test('pass and play gives the players turns and separate scores', () {
      final game = newGame(questions: 4, players: ['Nora', 'Omar'])..start();
      expect(game.awaitingHandoff, isTrue);
      expect(game.select(0), isFalse);

      for (var i = 0; i < 4; i++) {
        expect(game.player.name, i.isEven ? 'Nora' : 'Omar');
        game.confirmHandoff();
        game.select(i.isEven ? 0 : 1); // Nora right, Omar wrong
        game.next();
      }

      expect(game.phase, GamePhase.finished);
      expect(game.players[0].correct, 2);
      expect(game.players[1].score, 0);
      game.dispose();
    });
  });

  group('Day streak', () {
    final now = DateTime(2026, 12, 13, 20);
    DateTime daysAgo(int n) => DateTime(2026, 12, 13 - n, 9);

    test('counts consecutive days ending today', () {
      expect(currentStreak([daysAgo(0), daysAgo(0), daysAgo(1), daysAgo(2)], now), 3);
    });

    test('a streak from yesterday is still alive', () {
      expect(currentStreak([daysAgo(1), daysAgo(2)], now), 2);
    });

    test('a missed day ends it', () {
      expect(currentStreak([daysAgo(2), daysAgo(3)], now), 0);
      expect(currentStreak([daysAgo(0), daysAgo(2)], now), 1);
      expect(currentStreak(const [], now), 0);
    });
  });

  group('Challenge result comparison', () {
    test('the higher score wins', () {
      expect(compareChallenge(50, 40), ChallengeOutcome.won);
      expect(compareChallenge(30, 40), ChallengeOutcome.lost);
      expect(compareChallenge(40, 40), ChallengeOutcome.draw);
      expect(compareChallenge(40, null), ChallengeOutcome.waiting);
    });

    test('is seen from both sides of a challenge', () {
      Challenge challenge({required bool sent}) => Challenge(
        id: 'c',
        creatorName: 'Nora',
        opponentName: 'Omar',
        category: 'Science',
        difficulty: 'Easy',
        questions: const [],
        creatorScore: 60,
        opponentScore: 45,
        sent: sent,
      );
      expect(challenge(sent: true).outcome, ChallengeOutcome.won);
      expect(challenge(sent: true).otherName, 'Omar');
      expect(challenge(sent: false).outcome, ChallengeOutcome.lost);
      expect(challenge(sent: false).otherName, 'Nora');
    });
  });

  group('Voice commands', () {
    test('finds the command in a spoken sentence', () {
      expect(parseVoiceCommand('open the leaderboard'), VoiceCommand.leaderboard);
      expect(parseVoiceCommand('Daily challenge'), VoiceCommand.daily);
      expect(parseVoiceCommand('challenge a friend'), VoiceCommand.challenges);
      expect(parseVoiceCommand('pass & play'), VoiceCommand.passAndPlay);
      expect(parseVoiceCommand('start game'), VoiceCommand.startGame);
      expect(parseVoiceCommand('dark mode please'), VoiceCommand.darkMode);
      expect(parseVoiceCommand('go back'), VoiceCommand.back);
    });

    test('ignores speech that is not a command', () {
      expect(parseVoiceCommand('what a nice day'), isNull);
      expect(parseVoiceCommand(''), isNull);
    });
  });
}
