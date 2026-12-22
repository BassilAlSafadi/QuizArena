import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/viewmodels/quiz_game_view_model.dart';
import 'package:quiz_arena/views/widgets/answer_review.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';

/// Results & Review: final score, winner and every answer with its time.
class GameSummaryView extends StatelessWidget {
  final QuizGameViewModel game;
  final String? status;

  const GameSummaryView({super.key, required this.game, this.status});

  @override
  Widget build(BuildContext context) {
    final ranked = [...game.players]..sort((a, b) => b.score.compareTo(a.score));
    final best = ranked.first;
    final tied = game.isPassAndPlay && ranked[1].score == best.score;

    return PageBody(
      children: [
        Icon(Icons.emoji_events_rounded, color: context.colors.gold, size: 80),
        const SizedBox(height: AppSpacing.m),
        Text('Quiz Completed!',
            textAlign: TextAlign.center, style: context.text.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          !game.isPassAndPlay
              ? 'Your final score'
              : tied
                  ? 'It is a tie!'
                  : '${best.name} wins!',
          textAlign: TextAlign.center,
          style: context.text.bodyLarge,
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: best.score.toDouble()),
          duration: const Duration(milliseconds: 1200),
          builder: (context, value, child) => Text(
            '${value.toInt()}',
            textAlign: TextAlign.center,
            style: context.text.displaySmall?.copyWith(color: context.scheme.primary),
          ),
        ),
        if (status != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(status!, textAlign: TextAlign.center, style: context.text.titleMedium),
        ],
        const SizedBox(height: AppSpacing.l),
        ElevatedButton.icon(
          // Return all the way to the main screen with the bottom nav bar.
          onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
          icon: const Icon(Icons.home),
          label: const Text('BACK TO HOME'),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('REVIEW', style: context.text.labelMedium),
        const SizedBox(height: AppSpacing.s),
        for (final player in ranked) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              '${game.isPassAndPlay ? '${player.name}: ${player.score} points, ' : ''}'
              '${player.correct}/${player.answers.length} correct, '
              'total time ${formatSeconds(player.timeTakenMs)}',
              style: context.text.titleSmall,
            ),
          ),
          AnswerReviewList(answers: player.answers),
          const SizedBox(height: AppSpacing.m),
        ],
      ],
    );
  }
}
