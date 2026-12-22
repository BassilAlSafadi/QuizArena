import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';

class PasswordRulesHint extends StatelessWidget {
  final String password;

  const PasswordRulesHint({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final ok = context.colors.success;
    final rules = <({bool ok, String label})>[
      (ok: password.length >= 8, label: 'At least 8 characters'),
      (ok: RegExp(r'[A-Z]').hasMatch(password), label: 'One capital letter'),
      (
      ok: RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;`~]').hasMatch(password),
      label: 'One special character',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rule in rules)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Row(
              children: [
                Icon(
                  rule.ok ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 17,
                  color: rule.ok ? ok : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  rule.label,
                  style: context.text.bodySmall?.copyWith(
                    color: rule.ok ? ok : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
