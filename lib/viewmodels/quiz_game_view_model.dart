import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/game/scoring.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

/// A game is set up, then played, then finished.
enum GamePhase { setup, playing, finished }

/// Score and lifelines of one player.
class PlayerState {
  final String name;
  int score = 0;
  int correct = 0;
  int streak = 0;
  bool usedFiftyFifty = false;
  bool usedSkip = false;
  final List<MatchAnswer> answers = [];

  PlayerState(this.name);

  int get timeTakenMs => answers.fold(0, (sum, a) => sum + a.timeTakenMs);
}

/// All the rules of a running quiz: countdown, scoring, lifelines and turns.
/// The screen only draws this state and forwards taps.
class QuizGameViewModel extends ChangeNotifier {
  static const int questionDuration = 20;

  final List<QuizQuestion> questions;

  /// One entry for a solo game, 2-4 for Pass & Play (players take turns).
  final List<PlayerState> players;

  /// How long the right answer stays on screen.
  final Duration feedbackDelay;
  final Random _random;
  final DateTime Function() _now;

  /// Called when a new question is on screen (the view reads it aloud).
  VoidCallback? onTurnStarted;

  /// Called once, after the last question.
  VoidCallback? onFinished;

  GamePhase phase = GamePhase.setup;
  int index = 0;
  int secondsLeft = questionDuration;

  /// Null = not answered yet, -1 = time ran out.
  int? selected;
  Set<int> hiddenOptions = {};

  /// True while the phone is being passed to the next player.
  bool awaitingHandoff = false;

  /// Points won with the current answer (0 when wrong).
  int lastPoints = 0;

  Timer? _clock;
  Timer? _advance;
  DateTime _shownAt = DateTime.now();

  QuizGameViewModel({
    required this.questions,
    List<String> playerNames = const ['Player'],
    this.feedbackDelay = const Duration(milliseconds: 1200),
    Random? random,
    DateTime Function()? now,
  })  : players = [for (final n in playerNames) PlayerState(n)],
        _random = random ?? Random(),
        _now = now ?? DateTime.now;

  bool get isPassAndPlay => players.length > 1;
  bool get isAnswered => selected != null;
  QuizQuestion get question => questions[index];
  PlayerState get player => players[index % players.length];

  /// setup -> playing (or straight to finished when there are no questions).
  void start() {
    if (phase != GamePhase.setup) return;
    if (questions.isEmpty) {
      phase = GamePhase.finished;
      notifyListeners();
      return;
    }
    phase = GamePhase.playing;
    _prepareTurn();
  }

  void _prepareTurn() {
    selected = null;
    hiddenOptions = {};
    lastPoints = 0;
    secondsLeft = questionDuration;
    awaitingHandoff = isPassAndPlay;
    notifyListeners();
    if (!awaitingHandoff) _turnStarted();
  }

  /// The next player has the phone and is ready.
  void confirmHandoff() {
    if (!awaitingHandoff) return;
    awaitingHandoff = false;
    notifyListeners();
    _turnStarted();
  }

  void _turnStarted() {
    _shownAt = _now();
    onTurnStarted?.call();
  }

  /// Starts the countdown of the current question (after it has been read).
  void startClock() {
    if (phase != GamePhase.playing || isAnswered || awaitingHandoff) return;
    if (_clock?.isActive ?? false) return;
    _shownAt = _now();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  /// One second of the countdown.
  void tick() {
    if (phase != GamePhase.playing || isAnswered || awaitingHandoff) return;
    if (secondsLeft > 0) {
      secondsLeft--;
      notifyListeners();
    } else {
      _resolve(-1);
    }
  }

  /// Returns false when the answer is not accepted.
  bool select(int option) {
    if (phase != GamePhase.playing ||
        awaitingHandoff ||
        isAnswered ||
        hiddenOptions.contains(option)) {
      return false;
    }
    _resolve(option);
    return true;
  }

  void _resolve(int option) {
    _clock?.cancel();
    final current = player;
    final correct = option == question.correctAnswerIndex;
    current.streak = correct ? current.streak + 1 : 0;
    lastPoints = Scoring.points(
      correct: correct,
      secondsLeft: secondsLeft,
      duration: questionDuration,
      streak: current.streak,
    );
    current.score += lastPoints;
    if (correct) current.correct++;
    _record(option < 0 ? null : option);
    selected = option;
    notifyListeners();
    _advance = Timer(feedbackDelay, next);
  }

  void useFiftyFifty() {
    if (player.usedFiftyFifty || isAnswered || phase != GamePhase.playing) return;
    player.usedFiftyFifty = true;
    hiddenOptions = fiftyFiftyRemoved(question.correctAnswerIndex, _random);
    notifyListeners();
  }

  /// Skips the question without losing the streak.
  void skip() {
    if (player.usedSkip || isAnswered || phase != GamePhase.playing) return;
    _clock?.cancel();
    player.usedSkip = true;
    _record(null);
    next();
  }

  void next() {
    if (phase != GamePhase.playing) return;
    _clock?.cancel();
    _advance?.cancel();
    if (index < questions.length - 1) {
      index++;
      _prepareTurn();
    } else {
      phase = GamePhase.finished;
      notifyListeners();
      onFinished?.call();
    }
  }

  void _record(int? chosen) {
    final q = question;
    player.answers.add(MatchAnswer(
      question: q.question,
      chosenAnswer: chosen == null ? null : q.options[chosen],
      correctAnswer: q.options[q.correctAnswerIndex],
      isCorrect: chosen == q.correctAnswerIndex,
      timeTakenMs: chosen == null
          ? questionDuration * 1000
          : _now().difference(_shownAt).inMilliseconds,
    ));
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    super.dispose();
  }
}
