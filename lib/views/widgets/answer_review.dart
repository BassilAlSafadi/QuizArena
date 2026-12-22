import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/models/match_record.dart';

String formatSeconds(int milliseconds) =>
    '${(milliseconds / 1000).toStringAsFixed(1)} s';

/// Every answer of a game with the correct one and the time taken.
class AnswerReviewList extends StatelessWidget {
  final List<MatchAnswer> answers;
  const AnswerReviewList({super.key, required this.answers});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        for (var i = 0; i < answers.length; i++)
          Card(
            child: ListTile(
              leading: Icon(
                answers[i].isCorrect ? Icons.check_circle : Icons.cancel,
                color: answers[i].isCorrect ? colors.success : colors.danger,
              ),
              title: Text('${i + 1}. ${answers[i].question}', style: context.text.titleSmall),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your answer: ${answers[i].chosenAnswer ?? 'none (skipped or time up)'}'),
                    Text('Correct answer: ${answers[i].correctAnswer}'),
                    Text('Time: ${formatSeconds(answers[i].timeTakenMs)}',
                        style: context.text.bodySmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
