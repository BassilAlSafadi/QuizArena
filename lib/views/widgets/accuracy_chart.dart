import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';

/// Bar chart of the accuracy (0-1) of the latest games, oldest first.
class AccuracyChart extends StatelessWidget {
  final List<double> values;
  const AccuracyChart({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                label: '${(v * 100).round()} percent',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${(v * 100).round()}%', style: context.text.labelSmall),
                    const SizedBox(height: AppSpacing.xxs),
                    Container(
                      height: 120 * v + 2,
                      width: 40, // narrower when many games share the row
                      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
                      decoration: BoxDecoration(
                        color: context.scheme.primary,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppSpacing.xxs)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
