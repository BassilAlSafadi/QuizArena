import 'package:flutter/material.dart';

class PasswordRulesHint extends StatelessWidget {
  final String password;

  const PasswordRulesHint({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(
                  rule.ok ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 17,
                  color: rule.ok ? Colors.green : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  rule.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: rule.ok ? Colors.green : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
