import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/repositories/question_repository.dart';
import 'package:quiz_arena/viewmodels/quiz_loader_view_model.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

class GameModeScreen extends StatelessWidget {
  final String modeName;
  final String? category;
  final String? difficulty;
  final int? questionCount;
  final List<String> playerNames;

  const GameModeScreen({
    super.key,
    required this.modeName,
    this.category,
    this.difficulty,
    this.questionCount,
    this.playerNames = const [],
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(modeName),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 25),
              Icon(
                Icons.sports_esports,
                color: scheme.primary,
                size: 75,
              ),
              const SizedBox(height: 20),
              Text(
                modeName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Get ready to play!',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 30),

              // GAME INFORMATION
              _infoCard(
                context,
                icon: Icons.category,
                title: 'Category',
                value: category ?? 'Not selected',
              ),
              _infoCard(
                context,
                icon: Icons.signal_cellular_alt,
                title: 'Difficulty',
                value: difficulty ?? 'Not selected',
              ),
              _infoCard(
                context,
                icon: Icons.quiz,
                title: 'Number of Questions',
                value: '${questionCount ?? 10}',
              ),
              if (playerNames.isNotEmpty)
                _infoCard(
                  context,
                  icon: Icons.people,
                  title: 'Players',
                  value: playerNames.join(', '),
                ),

              const SizedBox(height: 30),

              // START GAME (loads the AI-generated questions first)
              _StartGameButton(
                modeName: modeName,
                category: category ?? 'General Knowledge',
                difficulty: difficulty ?? 'Medium',
                questionCount: questionCount ?? 10,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String value,
      }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// Start button: asks the view-model for the questions, then opens the quiz.
class _StartGameButton extends StatefulWidget {
  final String modeName;
  final String category;
  final String difficulty;
  final int questionCount;

  const _StartGameButton({
    required this.modeName,
    required this.category,
    required this.difficulty,
    required this.questionCount,
  });

  @override
  State<_StartGameButton> createState() => _StartGameButtonState();
}

class _StartGameButtonState extends State<_StartGameButton> {
  late final QuizLoaderViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = QuizLoaderViewModel(context.read<QuestionRepository>());
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final set = await _vm.load(
      category: widget.category,
      difficulty: widget.difficulty,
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
      QuestionSource.cache => 'Offline - playing saved questions.',
    };
    if (note != null) messenger.showSnackBar(SnackBar(content: Text(note)));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          questions: set.questions,
          modeName: widget.modeName,
          category: widget.category,
          difficulty: widget.difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton.icon(
          onPressed: _vm.isLoading ? null : _start,
          icon: _vm.isLoading
              ? const SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          label: Text(
            _vm.isLoading ? 'GENERATING QUESTIONS...' : 'START GAME',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }
}
