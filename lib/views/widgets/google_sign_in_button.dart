import 'package:flutter/material.dart';

/// "Continue with Google" button shared by the login and signup screens.
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback onPressed;
  const GoogleSignInButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Text('G', style: Theme.of(context).textTheme.titleLarge),
        label: const Text('Continue with Google'),
      ),
    );
  }
}
