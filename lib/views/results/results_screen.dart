import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/viewmodels/match_history_view_model.dart';
import 'package:quiz_arena/views/results/results_history_screen.dart';
import 'package:quiz_arena/views/widgets/answer_review.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

/// Match history from SQLite; tapping a game reviews its answers.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late final MatchRepository _matches;
  late final MatchHistoryViewModel _vm;

  @override
  void initState() {
    super.initState();
    _matches = context.read<MatchRepository>();
    _vm = MatchHistoryViewModel(_matches)..load();
    _matches.changes.addListener(_vm.load);
  }

  @override
  void dispose() {
    _matches.changes.removeListener(_vm.load);
    _vm.dispose();
    super.dispose();
  }

  void _review(MatchRecord match) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchReviewScreen(match: match, answers: _vm.answersOf(match)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: const [VoiceCommandButton(), ThemeToggleButton()],
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          if (_vm.matches.isNotEmpty) {
            return ResultsHistoryView(history: _vm, onOpen: _review);
          }
          return _vm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : const EmptyState(
                  icon: Icons.analytics_outlined,
                  title: 'Your Results',
                  message: 'Your previous games and scores will appear here.',
                );
        },
      ),
    );
  }
}

/// Review of a game from the history.
class MatchReviewScreen extends StatelessWidget {
  final MatchRecord match;
  final Future<List<MatchAnswer>> answers;

  const MatchReviewScreen({super.key, required this.match, required this.answers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review'), actions: const [ThemeToggleButton()]),
      body: FutureBuilder<List<MatchAnswer>>(
        future: answers,
        builder: (context, snapshot) {
          final list = snapshot.data;
          if (list == null) return const Center(child: CircularProgressIndicator());
          final time = list.fold(0, (sum, a) => sum + a.timeTakenMs);
          return PageBody(
            children: [
              Text('${match.score} points',
                  textAlign: TextAlign.center,
                  style: context.text.displaySmall?.copyWith(color: context.scheme.primary)),
              Text(
                '${match.playerName}  •  ${match.category}  •  ${match.difficulty}\n'
                '${match.correct}/${match.total} correct, total time ${formatSeconds(time)}',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.l),
              AnswerReviewList(answers: list),
            ],
          );
        },
      ),
    );
  }
}
