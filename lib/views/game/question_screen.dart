import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/local/results_store.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class QuestionScreen extends StatefulWidget {
  final List<QuizQuestion> questions;
  final String modeName;
  final String category;
  final String difficulty;
  const QuestionScreen({
    super.key,
    required this.questions,
    this.modeName = 'Solo',
    this.category = 'General',
    this.difficulty = 'Medium',
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const int questionDuration = 20;

  Timer? _timer;
  late final VoiceService _voice;
  int currentQuestionIndex = 0;
  int secondsLeft = questionDuration;
  int score = 0;

  bool usedFiftyFifty = false;
  bool usedSkip = false;
  bool isAnswered = false;
  bool isCompleted = false;

  int? selectedAnswerIndex;

  Set<int> hiddenOptions = {};

  // Saved to SQLite (match_answers) when the game ends.
  final List<MatchAnswer> _answers = [];
  DateTime _shownAt = DateTime.now();

  QuizQuestion get currentQuestion => widget.questions[currentQuestionIndex];

  @override
  void initState() {
    super.initState();
    _voice = context.read<VoiceService>();

    if (widget.questions.isNotEmpty) {
      _startTimer();
    } else {
      isCompleted = true;
    }
  }

  // ==========================================================
  // COUNTDOWN TIMER
  // ==========================================================
  void _askByVoice() {
    final q = currentQuestion;
    _voice.readAndListen(
      question: q.question,
      options: q.options,
      isHidden: (i) => hiddenOptions.contains(i),
      onAnswer: (i) {
        if (mounted && !isAnswered) _selectAnswer(i);
      },
    );
  }
  void _startTimer() {
    _timer?.cancel();

    secondsLeft = questionDuration;
    _shownAt = DateTime.now();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted || isAnswered || isCompleted) {
          timer.cancel();
          return;
        }

        if (secondsLeft > 0) {
          setState(() {
            secondsLeft--;
          });
        } else {
          timer.cancel();
          _timeOut();
        }
      },
    );
    _askByVoice();
  }

  void _timeOut() {
    if (isAnswered || isCompleted) return;
    _voice.stop();
    _recordAnswer(null);

    setState(() {
      isAnswered = true;
      selectedAnswerIndex = -1;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _nextQuestion();
      }
    });
  }

  // ==========================================================
  // SELECT ANSWER
  // ==========================================================

  void _selectAnswer(int index) {
    if (isAnswered || hiddenOptions.contains(index)) return;
    _voice.stop();

    _timer?.cancel();
    _recordAnswer(index);

    setState(() {
      selectedAnswerIndex = index;
      isAnswered = true;

      if (index == currentQuestion.correctAnswerIndex) {
        score += 10;
      }
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _nextQuestion();
      }
    });
  }

  // ==========================================================
  // 50 / 50 LIFELINE
  // ==========================================================

  void _useFiftyFifty() {
    if (usedFiftyFifty || isAnswered || isCompleted) return;

    final correctIndex = currentQuestion.correctAnswerIndex;

    final wrongIndexes = List.generate(4, (i) => i)
        .where((i) => i != correctIndex)
        .toList();

    wrongIndexes.shuffle();

    setState(() {
      usedFiftyFifty = true;

      // Remove two incorrect options.
      hiddenOptions = wrongIndexes.take(2).toSet();
    });
  }

  // ==========================================================
  // SKIP LIFELINE
  // ==========================================================

  void _useSkip() {
    if (usedSkip || isAnswered || isCompleted) return;
    _voice.stop();
    _recordAnswer(null);

    setState(() {
      usedSkip = true;
    });

    _nextQuestion();
  }

  /// Remembers how the current question was answered ([chosen] null = skipped
  /// or timed out) so the review and the history can be stored in SQLite.
  void _recordAnswer(int? chosen) {
    final q = currentQuestion;
    _answers.add(MatchAnswer(
      question: q.question,
      chosenAnswer: chosen == null ? null : q.options[chosen],
      correctAnswer: q.options[q.correctAnswerIndex],
      isCorrect: chosen == q.correctAnswerIndex,
      timeTakenMs: chosen == null
          ? questionDuration * 1000
          : DateTime.now().difference(_shownAt).inMilliseconds,
    ));
  }

  // ==========================================================
  // NEXT QUESTION
  // ==========================================================

  void _nextQuestion() {
    _timer?.cancel();

    if (!mounted) return;

    if (currentQuestionIndex < widget.questions.length - 1) {
      setState(() {
        currentQuestionIndex++;

        secondsLeft = questionDuration;
        isAnswered = false;
        selectedAnswerIndex = null;
        hiddenOptions = {};
      });

      _startTimer();
    } else {
      // Saved automatically to the device by AppStorage listeners.
      final result = GameResult(
        mode: widget.modeName,
        category: widget.category,
        difficulty: widget.difficulty,
        score: score,
        correct: score ~/ 10, // 10 points per correct answer
        total: widget.questions.length,
        date: DateTime.now(),
      );
      ResultsStore.add(result);
      LeaderboardStore.addScore(LeaderboardStore.currentPlayer, score);
      // Offline-first: match + answers + upload queue are saved in SQLite in
      // one transaction; the SyncService uploads the score when online.
      context.read<MatchRepository>().saveGame(
          result, LeaderboardStore.currentPlayer, List.of(_answers));
      // Reset the "streak is about to end" reminder.
      context.read<NotificationService>().onGameFinished();
      setState(() {
        isCompleted = true;
      });
    }
  }

  // ==========================================================
  // ANSWER COLOR
  // ==========================================================

  Color _answerColor(int index, ColorScheme scheme) {
    if (!isAnswered) {
      return scheme.surface;
    }

    if (index == currentQuestion.correctAnswerIndex) {
      return Colors.green.withValues(alpha: 0.18);
    }

    if (index == selectedAnswerIndex) {
      return Colors.red.withValues(alpha: 0.18);
    }

    return scheme.surface;
  }

  Color _answerBorderColor(int index, ColorScheme scheme) {
    if (!isAnswered) {
      return index == selectedAnswerIndex
          ? scheme.primary
          : scheme.outlineVariant;
    }

    if (index == currentQuestion.correctAnswerIndex) {
      return Colors.green;
    }

    if (index == selectedAnswerIndex) {
      return Colors.red;
    }

    return scheme.outlineVariant;
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _voice.stop();
    _timer?.cancel();
    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Quiz Arena',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: _voice.enabled,
            builder: (_, on, __) => IconButton(
              tooltip: on ? 'Turn voice off' : 'Turn voice on',
              icon: Icon(on ? Icons.volume_up : Icons.volume_off),
              onPressed: () {
                final turnOn = !on;
                _voice.enabled.value = turnOn;
                if (turnOn && !isAnswered && !isCompleted) {
                  _askByVoice();
                } else {
                  _voice.stop();
                }
              },
            ),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: SafeArea(
        child: isCompleted
            ? _buildResultScreen(scheme)
            : _buildQuestionScreen(scheme),
      ),
    );
  }

  // ==========================================================
  // QUESTION UI
  // ==========================================================

  Widget _buildQuestionScreen(ColorScheme scheme) {
    final progress = secondsLeft / questionDuration;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // QUESTION NUMBER AND SCORE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentQuestionIndex + 1}/${widget.questions.length}',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.stars_rounded, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Score: $score',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // QUESTION PROGRESS
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (currentQuestionIndex + 1) / widget.questions.length,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
            ),
          ),

          const SizedBox(height: 25),

          // COUNTDOWN TIMER
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: secondsLeft <= 5
                    ? Colors.red.withValues(alpha: 0.15)
                    : scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: secondsLeft <= 5 ? Colors.red : scheme.primary,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: secondsLeft <= 5 ? Colors.red : scheme.primary,
                    size: 25,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$secondsLeft sec',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: secondsLeft <= 5 ? Colors.red : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          // TIMER PROGRESS
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(currentQuestionIndex),
              tween: Tween(begin: 1, end: progress),
              duration: const Duration(milliseconds: 400),
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    secondsLeft <= 5 ? Colors.red : scheme.primary,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 30),

          // QUESTION CARD WITH ANIMATION
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.15, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Container(
              key: ValueKey(currentQuestionIndex),
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: scheme.primary,
                    size: 38,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    currentQuestion.question,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          // ANSWER OPTIONS
          ...List.generate(4, (index) {
            if (hiddenOptions.contains(index)) {
              return const SizedBox(height: 0);
            }

            final labels = ['A', 'B', 'C', 'D'];

            final isCorrect = index == currentQuestion.correctAnswerIndex;
            final isSelected = index == selectedAnswerIndex;

            return Padding(
              key: ValueKey('question_${currentQuestionIndex}_option_$index'),
              padding: const EdgeInsets.only(bottom: 13),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: _answerColor(index, scheme),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _answerBorderColor(index, scheme),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _selectAnswer(index),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: isAnswered && isCorrect
                              ? Colors.green
                              : isAnswered && isSelected
                              ? Colors.red
                              : scheme.primary.withValues(alpha: 0.15),
                          child: Text(
                            labels[index],
                            style: TextStyle(
                              color: isAnswered && (isCorrect || isSelected)
                                  ? Colors.white
                                  : scheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            currentQuestion.options[index],
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isAnswered && isCorrect)
                          const Icon(Icons.check_circle, color: Colors.green),
                        if (isAnswered && isSelected && !isCorrect)
                          const Icon(Icons.cancel, color: Colors.red),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          // ANSWER FEEDBACK
          if (isAnswered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text(
                  selectedAnswerIndex == -1
                      ? 'Time is up!'
                      : selectedAnswerIndex ==
                      currentQuestion.correctAnswerIndex
                      ? 'Correct answer! +10 points'
                      : 'Incorrect answer!',
                  style: TextStyle(
                    color: selectedAnswerIndex ==
                        currentQuestion.correctAnswerIndex
                        ? Colors.green
                        : Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 25),

          // LIFELINES
          Text(
            'LIFELINES',
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 1.3,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _buildLifeline(
                  icon: Icons.filter_2,
                  title: '50 / 50',
                  subtitle: 'Remove 2 answers',
                  used: usedFiftyFifty,
                  onTap: _useFiftyFifty,
                  scheme: scheme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildLifeline(
                  icon: Icons.skip_next_rounded,
                  title: 'Skip',
                  subtitle: 'Next question',
                  used: usedSkip,
                  onTap: _useSkip,
                  scheme: scheme,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }

  // ==========================================================
  // LIFELINE BUTTON
  // ==========================================================

  Widget _buildLifeline({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool used,
    required VoidCallback onTap,
    required ColorScheme scheme,
  }) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: used ? 0.4 : 1,
      child: InkWell(
        onTap: used || isAnswered ? null : onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(icon, color: scheme.primary, size: 27),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                used ? 'Already used' : subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // RESULT SCREEN
  // ==========================================================

  Widget _buildResultScreen(ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: Colors.amber,
              size: 100,
            ),
            const SizedBox(height: 25),
            Text(
              'Quiz Completed!',
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Your final score',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score.toDouble()),
              duration: const Duration(milliseconds: 1200),
              builder: (context, value, child) {
                return Text(
                  '${value.toInt()}',
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Return all the way to the main screen with the bottom nav bar.
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                icon: const Icon(Icons.home),
                label: const Text('BACK TO HOME'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
