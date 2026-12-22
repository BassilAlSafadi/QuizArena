import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/views/widgets/auth_background.dart';
import 'package:quiz_arena/views/widgets/auth_card.dart';

/// Password recovery: Firebase emails a reset link.
class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _send() async {
    if (!_email.text.contains('@')) {
      _message('Please enter a valid email');
      return;
    }
    setState(() => _sending = true);
    final error = await context.read<AuthRepository>().sendPasswordReset(_email.text);
    if (!mounted) return;
    setState(() => _sending = false);
    _message(error ?? 'Check your email for a link to reset the password');
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: AuthCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Reset password',
                      textAlign: TextAlign.center, style: context.text.headlineMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Enter the email of your account.',
                      textAlign: TextAlign.center, style: context.text.bodySmall),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  ElevatedButton(
                    onPressed: _sending ? null : _send,
                    child: const Text('SEND RESET LINK'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back to login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
