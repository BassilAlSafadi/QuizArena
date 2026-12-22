import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/viewmodels/quiz_loader_view_model.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class GameModeScreen extends StatelessWidget {
  final String modeName;
  final String? category;
  final String? difficulty;
  final int? questionCount;
  final List<String> playerNames;
  final ({String uid, String nickname})? friend;

  const GameModeScreen({
    super.key,
    required this.modeName,
    this.category,
    this.difficulty,
    this.questionCount,
    this.playerNames = const [],
    this.friend,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(modeName),
        actions: const [ThemeToggleButton()],
      ),
      body: PageBody(
        children: [
          Icon(Icons.sports_esports, color: context.scheme.primary, size: 72),
          const SizedBox(height: AppSpacing.m),
          Text(modeName,
              textAlign: TextAlign.center, style: context.text.headlineMedium),
          const SizedBox(height: AppSpacing.s),
          Text('Get ready to play!',
              textAlign: TextAlign.center, style: context.text.bodyLarge),
          const SizedBox(height: AppSpacing.xl),

          // GAME INFORMATION
          _infoCard(context, Icons.category, 'Category', category ?? 'Not selected'),
          _infoCard(context, Icons.signal_cellular_alt, 'Difficulty',
              difficulty ?? 'Not selected'),
          _infoCard(context, Icons.quiz, 'Number of Questions', '${questionCount ?? 10}'),
          if (playerNames.isNotEmpty)
            _infoCard(context, Icons.people, 'Players', playerNames.join(', ')),
          if (friend != null)
            _infoCard(context, Icons.send, 'Challenge for', friend!.nickname),

          const SizedBox(height: AppSpacing.l),

          // START GAME (loads the AI-generated questions first)
          _StartGameButton(
            setup: QuizSetup(
              mode: modeName,
              category: category ?? 'General Knowledge',
              difficulty: difficulty ?? 'Medium',
              playerNames: playerNames,
              friend: friend,
            ),
            questionCount: questionCount ?? 10,
          ),
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context, IconData icon, String title, String value) =>
      Card(
        child: ListTile(
          leading: Icon(icon, color: context.scheme.primary),
          title: Text(title, style: context.text.bodySmall),
          subtitle: Text(value, style: context.text.titleSmall),
        ),
      );
}


/// Start button: asks the view-model for the questions, then opens the quiz.
class _StartGameButton extends StatefulWidget {
  final QuizSetup setup;
  final int questionCount;

  const _StartGameButton({required this.setup, required this.questionCount});

  @override
  State<_StartGameButton> createState() => _StartGameButtonState();
}

class _StartGameButtonState extends State<_StartGameButton> {
  late final QuizLoaderViewModel _vm;

  /// The daily challenge can only be completed once a day.
  bool _doneToday = false;

  bool get _isDaily => widget.setup.mode == QuizSetup.daily;

  @override
  void initState() {
    super.initState();
    _vm = QuizLoaderViewModel(context.read<QuestionRepository>());
    if (_isDaily) _checkDaily();
  }

  Future<void> _checkDaily() async {
    final done = await context
        .read<MatchRepository>()
        .playedDailyChallenge(DateTime.now());
    if (mounted) setState(() => _doneToday = done);
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final set = _isDaily
        ? await _vm.loadDaily()
        : await _vm.load(
            category: widget.setup.category,
            difficulty: widget.setup.difficulty,
            count: widget.questionCount,
          );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    if (set == null) {
      messenger.showSnackBar(SnackBar(content: Text(_vm.error ?? 'Could not load questions')));
      return;
    }
    final note = switch (set.source) {
      QuestionSource.gemini => null,
      QuestionSource.openTrivia => 'AI unavailable - using Open Trivia DB questions.',
      QuestionSource.cache => _isDaily ? null : 'Offline - playing saved questions.',
    };
    if (note != null) messenger.showSnackBar(SnackBar(content: Text(note)));

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(questions: set.questions, setup: widget.setup),
      ),
    );
    if (mounted && _isDaily) await _checkDaily();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _vm.isLoading || _doneToday ? null : _start,
          icon: _vm.isLoading
              ? const SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          label: Text(_doneToday
              ? 'DONE FOR TODAY - COME BACK TOMORROW'
              : _vm.isLoading
                  ? 'GENERATING QUESTIONS...'
                  : 'START GAME'),
        ),
      ),
    );
  }
}
