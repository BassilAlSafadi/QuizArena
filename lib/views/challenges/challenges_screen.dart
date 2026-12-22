import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/challenge_outcome.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/viewmodels/challenges_view_model.dart';
import 'package:quiz_arena/views/game/game_setup_screen.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

/// Friend challenges: the ones received and the ones sent, with results.
class ChallengesScreen extends StatefulWidget {
  final bool showSent;
  const ChallengesScreen({super.key, this.showSent = false});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  late final ChallengesViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ChallengesViewModel(context.read<ChallengeRepository>())..load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) await _vm.load();
  }

  /// Plays the exact questions stored with the challenge.
  void _play(Challenge c) => _open(QuestionScreen(
        questions: c.questions,
        setup: QuizSetup(
          mode: QuizSetup.challenge,
          category: c.category,
          difficulty: c.difficulty,
          answering: (id: c.id, creatorName: c.creatorName, creatorScore: c.creatorScore),
        ),
      ));

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.showSent ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Challenges'),
          actions: const [ThemeToggleButton()],
          bottom: const TabBar(tabs: [Tab(text: 'Received'), Tab(text: 'Sent')]),
        ),
        floatingActionButton: _vm.isAvailable
            ? FloatingActionButton.extended(
                onPressed: () => _open(
                    const GameSetupScreen(modeName: QuizSetup.challenge)),
                icon: const Icon(Icons.add),
                label: const Text('New challenge'),
              )
            : null,
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            if (!_vm.isAvailable) {
              return const EmptyState(
                icon: Icons.lock_outline,
                title: 'Sign in to challenge friends',
                message: 'Challenges need an online account.',
              );
            }
            if (_vm.isLoading) return const Center(child: CircularProgressIndicator());
            if (_vm.error != null) {
              return EmptyState(
                  icon: Icons.cloud_off, title: 'Challenges unavailable', message: _vm.error!);
            }
            return TabBarView(children: [_list(_vm.received), _list(_vm.sent)]);
          },
        ),
      ),
    );
  }

  Widget _list(List<Challenge> challenges) {
    if (challenges.isEmpty) {
      return const EmptyState(
        icon: Icons.sports_esports,
        title: 'Nothing here yet',
        message: 'Challenges appear here.',
      );
    }
    return PageBody(children: [for (final c in challenges) _tile(c)]);
  }

  Widget _tile(Challenge c) {
    final colors = context.colors;
    final (label, color) = switch (c.outcome) {
      ChallengeOutcome.won => ('You won', colors.success),
      ChallengeOutcome.lost => ('You lost', colors.danger),
      ChallengeOutcome.draw => ('Draw', colors.warning),
      ChallengeOutcome.waiting => (c.sent ? 'Waiting for ${c.otherName}' : 'Your turn', colors.info),
    };
    final scores = c.outcome == ChallengeOutcome.waiting
        ? ''
        : '  ${c.myScore} - ${c.theirScore}';
    return Card(
      child: ListTile(
        leading: Icon(c.sent ? Icons.call_made : Icons.call_received),
        title: Text('${c.sent ? 'To' : 'From'} ${c.otherName}', style: context.text.titleSmall),
        subtitle: Text(
          '${c.category} • ${c.difficulty} • ${c.questions.length} questions\n$label$scores',
          style: context.text.bodySmall?.copyWith(color: color),
        ),
        trailing: !c.sent && c.opponentScore == null
            ? ElevatedButton(onPressed: () => _play(c), child: const Text('PLAY'))
            : null,
      ),
    );
  }
}
