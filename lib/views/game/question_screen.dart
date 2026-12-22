import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/viewmodels/quiz_game_view_model.dart';
import 'package:quiz_arena/viewmodels/quiz_result_view_model.dart';
import 'package:quiz_arena/views/game/game_summary_view.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class QuestionScreen extends StatefulWidget {
  final List<QuizQuestion> questions;
  final QuizSetup setup;

  const QuestionScreen({
    super.key,
    required this.questions,
    this.setup = const QuizSetup(),
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const _labels = ['A', 'B', 'C', 'D'];

  late final VoiceService _voice;
  late final QuizGameViewModel _game;
  late final QuizResultViewModel _results;

  @override
  void initState() {
    super.initState();
    _voice = context.read<VoiceService>();
    final setup = widget.setup;
    final online = setup.friend != null || setup.answering != null;
    _results = QuizResultViewModel(
      context.read<MatchRepository>(),
      online ? context.read<ChallengeRepository>() : null,
    );
    _game =
        QuizGameViewModel(
            questions: widget.questions,
            playerNames: setup.playerNames.isEmpty
                ? [AppStorage.playerName]
                : setup.playerNames,
          )
          ..onTurnStarted = _askByVoice
          ..onFinished = _finish;
    _game.start();
  }

  /// Reads the question and listens for the answer; the countdown starts once
  /// the question has been read (or immediately when voice is off).
  void _askByVoice() {
    if (!_voice.enabled.value) {
      _game.startClock();
      return;
    }
    final index = _game.index;
    final q = _game.question;
    _voice
        .readAndListen(
          question: q.question,
          options: q.options,
          isHidden: (i) => _game.hiddenOptions.contains(i),
          onSpoken: () {
            if (mounted && _game.index == index) _game.startClock();
          },
          onAnswer: (i) {
            if (mounted && _game.index == index) _select(i);
          },
        )
        .catchError((_) {
          if (mounted) _game.startClock(); // no text-to-speech on this device
        });
  }

  void _select(int index) {
    if (_game.select(index)) _voice.stop();
  }

  void _skip() {
    _voice.stop();
    _game.skip();
  }

  void _finish() {
    _voice.stop();
    _results.save(_game, widget.setup, AppStorage.playerName);
    // Reset the "streak is about to end" reminder.
    context.read<NotificationService>().onGameFinished();
  }

  @override
  void dispose() {
    _voice.stop();
    _game.dispose();
    _results.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: _voice.enabled,
            builder: (_, on, __) => IconButton(
              tooltip: on ? 'Turn voice off' : 'Turn voice on',
              icon: Icon(on ? Icons.volume_up : Icons.volume_off),
              onPressed: () {
                _voice.enabled.value = !on;
                AppStorage.setVoiceEnabled(!on);
                if (on) {
                  _voice.stop();
                  _game.startClock();
                } else if (_game.phase == GamePhase.playing &&
                    !_game.isAnswered &&
                    !_game.awaitingHandoff) {
                  _askByVoice();
                }
              },
            ),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_game, _results]),
        builder: (context, _) {
          if (_game.phase == GamePhase.finished) {
            return _game.questions.isEmpty
                ? const EmptyState(
                    icon: Icons.quiz_outlined,
                    title: 'No questions',
                    message: 'This quiz has no questions to play.',
                  )
                : GameSummaryView(game: _game, status: _results.status);
          }
          return _game.awaitingHandoff ? _buildHandoff() : _buildQuestion();
        },
      ),
    );
  }

  Widget _buildHandoff() {
    final player = _game.player;
    return PageBody(
      children: [
        const SizedBox(height: AppSpacing.xxl),
        Icon(Icons.phone_android, size: 80, color: context.scheme.primary),
        const SizedBox(height: AppSpacing.l),
        Text(
          'Pass the phone to ${player.name}',
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Question ${_game.index + 1}/${_game.questions.length}  •  ${player.score} points',
          textAlign: TextAlign.center,
          style: context.text.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton(
          onPressed: _game.confirmHandoff,
          child: const Text('I AM READY'),
        ),
      ],
    );
  }

  Widget _buildQuestion() {
    final scheme = context.scheme;
    final colors = context.colors;
    final game = _game;
    final player = game.player;
    final hurry = game.secondsLeft <= 5;
    final timerColor = hurry ? colors.danger : scheme.primary;

    // A phone in landscape is too short to stack everything, so the question
    // and the countdown go on the left and the answers on the right.
    final sideBySide = isShortAndWide(context);

    final questionPart = <Widget>[
      // Question number and score
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Question ${game.index + 1}/${game.questions.length}',
              style: context.text.titleMedium,
            ),
          ),
          Flexible(
            child: Chip(
              avatar: Icon(Icons.stars_rounded, color: scheme.primary),
              label: Text(
                game.isPassAndPlay
                    ? '${player.name}: ${player.score}'
                    : 'Score: ${player.score}',
                overflow: TextOverflow.ellipsis,
                style: context.text.labelLarge,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.s),
      LinearProgressIndicator(
        value: (game.index + 1) / game.questions.length,
        minHeight: 8,
        borderRadius: BorderRadius.circular(AppSpacing.radiusS),
      ),
      SizedBox(height: sideBySide ? AppSpacing.s : AppSpacing.l),

      // Countdown
      Row(
        children: [
          Icon(Icons.timer_outlined, color: timerColor),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '${game.secondsLeft} sec',
            style: context.text.titleLarge?.copyWith(color: timerColor),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: LinearProgressIndicator(
              value: game.secondsLeft / QuizGameViewModel.questionDuration,
              minHeight: 6,
              color: timerColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusS),
            ),
          ),
        ],
      ),
      SizedBox(height: sideBySide ? AppSpacing.s : AppSpacing.l),

      // Question card
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.15, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: Card(
          key: ValueKey(game.index),
          child: Padding(
            padding: EdgeInsets.all(sideBySide ? AppSpacing.m : AppSpacing.xl),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                game.question.question,
                textAlign: TextAlign.center,
                style: sideBySide
                    ? context.text.titleMedium
                    : context.text.titleLarge,
              ),
            ),
          ),
        ),
      ),
    ];

    final answerPart = <Widget>[
      _buildOptions(),

      if (game.isAnswered)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            game.selected == -1
                ? 'Time is up!'
                : game.lastPoints > 0
                ? 'Correct answer! +${game.lastPoints} points'
                : 'Incorrect answer!',
            textAlign: TextAlign.center,
            style: context.text.titleMedium?.copyWith(
              color: game.lastPoints > 0 ? colors.success : colors.danger,
            ),
          ),
        ),
      SizedBox(height: sideBySide ? AppSpacing.s : AppSpacing.l),

      if (!sideBySide) ...[
        Text('LIFELINES', style: context.text.labelMedium),
        const SizedBox(height: AppSpacing.s),
      ],
      Row(
        children: [
          Expanded(
            child: _lifeline(
              Icons.filter_2,
              '50 / 50',
              'Remove 2 answers',
              player.usedFiftyFifty,
              game.useFiftyFifty,
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: _lifeline(
              Icons.skip_next_rounded,
              'Skip',
              'Next question',
              player.usedSkip,
              _skip,
            ),
          ),
        ],
      ),
    ];

    if (sideBySide) {
      return PageBody(
        maxWidth: 1200,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: Column(children: questionPart)),
              const SizedBox(width: AppSpacing.l),
              Expanded(flex: 3, child: Column(children: answerPart)),
            ],
          ),
        ],
      );
    }
    return PageBody(
      maxWidth: 900,
      children: [
        ...questionPart,
        const SizedBox(height: AppSpacing.m),
        ...answerPart,
      ],
    );
  }

  /// One column on phones, a 2x2 grid on tablets and in landscape.
  Widget _buildOptions() {
    if (!isWide(context)) {
      return Column(
        children: [
          for (var i = 0; i < 4; i++)
            if (!_game.hiddenOptions.contains(i)) _option(i),
        ],
      );
    }
    Widget cell(int i) => Expanded(
      child: _game.hiddenOptions.contains(i) ? const SizedBox() : _option(i),
    );
    return Column(
      children: [
        for (var row = 0; row < 2; row++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cell(row * 2),
                const SizedBox(width: AppSpacing.s),
                cell(row * 2 + 1),
              ],
            ),
          ),
      ],
    );
  }

  Widget _option(int index) {
    final scheme = context.scheme;
    final colors = context.colors;
    final answered = _game.isAnswered;
    final isCorrect = index == _game.question.correctAnswerIndex;
    final isSelected = index == _game.selected;
    final Color? highlight = !answered
        ? null
        : isCorrect
        ? colors.success
        : isSelected
        ? colors.danger
        : null;

    return Card(
      key: ValueKey('question_${_game.index}_option_$index'),
      color: highlight?.withValues(alpha: 0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        side: BorderSide(color: highlight ?? scheme.outlineVariant, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        onTap: () => _select(index),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: highlight ?? scheme.primaryContainer,
                child: Text(
                  _labels[index],
                  style: context.text.labelLarge?.copyWith(
                    color: highlight != null
                        ? scheme.surface
                        : scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Text(
                  _game.question.options[index],
                  style: context.text.titleSmall,
                ),
              ),
              if (answered && isCorrect)
                Icon(Icons.check_circle, color: colors.success),
              if (answered && isSelected && !isCorrect)
                Icon(Icons.cancel, color: colors.danger),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lifeline(
    IconData icon,
    String title,
    String subtitle,
    bool used,
    VoidCallback onTap,
  ) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: used ? 0.4 : 1,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          onTap: used || _game.isAnswered ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s),
            child: Column(
              children: [
                Icon(icon, color: context.scheme.primary),
                const SizedBox(height: AppSpacing.xs),
                Text(title, style: context.text.titleSmall),
                Text(
                  used ? 'Already used' : subtitle,
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
