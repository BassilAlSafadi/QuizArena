import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/views/auth/forgot_password_screen.dart';
import 'package:quiz_arena/views/auth/login_success_dialog.dart';
import 'package:quiz_arena/views/auth/signup_screen.dart';
import 'package:quiz_arena/views/home/main_navigation_screen.dart';
import 'package:quiz_arena/views/widgets/auth_background.dart';
import 'package:quiz_arena/views/widgets/auth_card.dart';
import 'package:quiz_arena/views/widgets/google_sign_in_button.dart';
import 'package:quiz_arena/views/widgets/password_rules_hint.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool hidePassword = true;

  @override
  void initState() {
    super.initState();
    passwordController.addListener(_refreshPasswordHint);
  }

  void _refreshPasswordHint() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    passwordController.removeListener(_refreshPasswordHint);
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      _showMessage('Please fill in all fields');
      return;
    }

    final passwordError = passwordRequirementError(passwordController.text);
    if (passwordError != null) {
      _showMessage(passwordError);
      return;
    }

    // NEW: check the saved account (email + password hash).
    final error = await context.read<AuthRepository>().login(
      emailController.text,
      passwordController.text,
    );
    if (error != null) {
      _showMessage(error);
      return;
    }

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const LoginSuccessDialog(),
    );

    if (!mounted) return;

    // FIX: go to MainNavigationScreen (which contains the bottom
    // navigation bar) instead of HomeScreen directly.
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const MainNavigationScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Future<void> googleSignIn() async {
    final error = await context.read<AuthRepository>().signInWithGoogle();
    if (error != null) {
      _showMessage(error);
      return;
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  Future<void> continueAsGuest() async {
    await context.read<AuthRepository>().continueAsGuest();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return AuthBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.xxl, AppSpacing.xl, AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: AuthCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/quiz_arena_logo.jpg',
                    height: 105,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        Icon(Icons.quiz, size: 85, color: scheme.primary),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  Text('Welcome Back!', style: context.text.headlineMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Login to continue your Quiz Arena journey',
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: passwordController,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          hidePassword ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() => hidePassword = !hidePassword);
                        },
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                              email: emailController.text.trim()),
                        ),
                      ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
                  PasswordRulesHint(password: passwordController.text),
                  const SizedBox(height: AppSpacing.l),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: login,
                      child: const Text('LOGIN'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  GoogleSignInButton(onPressed: googleSignIn),
                  TextButton.icon(
                    onPressed: continueAsGuest,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Continue as guest'),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text("Don't have an account?", style: context.text.bodySmall),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SignupScreen()),
                        ),
                        child: const Text('Sign Up'),
                      ),
                    ],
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
