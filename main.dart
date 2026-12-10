import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Global theme state. The ValueListenableBuilder in MyApp rebuilds the
/// MaterialApp whenever the user switches between light and dark mode.
final ValueNotifier<ThemeMode> themeNotifier =
ValueNotifier<ThemeMode>(ThemeMode.dark);

// CHANGED: main is async so saved data can be loaded before the app starts.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.init();
  runApp(const MyApp());
}

// ============================================================
// APP + THEMES
// ============================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Quiz Arena',
          themeMode: currentMode,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOut,
          // CHANGED: skip the login screen when a user is already saved.
          home: AppStorage.currentEmail != null
              ? const MainNavigationScreen()
              : const LoginScreen(),
        );
      },
    );
  }

  ThemeData _buildLightTheme() {
    const seed = Color(0xFF7040C8);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
        surface: const Color(0xFFF7F5FC),
      ),
      scaffoldBackgroundColor: const Color(0xFFF3F1F8),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF3F1F8),
        foregroundColor: Color(0xFF211B2D),
        elevation: 0,
        centerTitle: true,
      ),
      cardColor: Colors.white,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Color(0xFF777181)),
        prefixIconColor: const Color(0xFF777181),
        suffixIconColor: const Color(0xFF777181),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0DCE8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0DCE8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF7040C8),
            width: 1.6,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    const seed = Color(0xFF9B72F2);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.dark,
        surface: const Color(0xFF1B1E30),
      ),
      scaffoldBackgroundColor: const Color(0xFF101322),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1B1E30),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardColor: const Color(0xFF1B1E30),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF292D42),
        hintStyle: const TextStyle(color: Colors.white60),
        prefixIconColor: Colors.white70,
        suffixIconColor: Colors.white70,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF9B72F2),
            width: 1.6,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ============================================================
// SHARED THEME TOGGLE
// ============================================================

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        final isDark = currentMode == ThemeMode.dark;

        return IconButton(
          tooltip: isDark ? 'Bright Mode' : 'Dark Mode',
          icon: Icon(
            isDark ? Icons.light_mode : Icons.dark_mode,
            color: isDark ? Colors.amber : Colors.deepPurple,
          ),
          onPressed: () {
            themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
          },
        );
      },
    );
  }
}

// ============================================================
// PASSWORD VALIDATION
// ============================================================

String? passwordRequirementError(String password) {
  if (password.length < 8) {
    return 'Password must be at least 8 characters';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must contain a capital letter';
  }
  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;`~]').hasMatch(password)) {
    return 'Password must contain a special character';
  }
  return null;
}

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

// ============================================================
// REUSABLE BACKGROUND + AUTH CARD
// ============================================================

class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, _) {
        final isDark = currentMode == ThemeMode.dark;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor:
          isDark ? const Color(0xFF101322) : const Color(0xFFF3F1F8),
          body: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: isDark ? 0.13 : 0.07,
                  child: Image.asset(
                    'Assets/quiz_arena_logo.jpg',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: ColoredBox(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.42)
                      : const Color(0xFFF3F1F8).withValues(alpha: 0.72),
                ),
              ),
              SafeArea(
                child: Stack(
                  children: [
                    child,
                    Positioned(
                      top: 4,
                      right: 12,
                      child: Material(
                        color: scheme.surface.withValues(alpha: 0.85),
                        shape: const CircleBorder(),
                        child: const ThemeToggleButton(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AuthCard extends StatelessWidget {
  final Widget child;

  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withValues(alpha: isDark ? 0.20 : 0.10),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: child,
    );
  }
}

// ============================================================
// LOGIN SUCCESS DIALOG
// ============================================================

class LoginSuccessDialog extends StatefulWidget {
  const LoginSuccessDialog({super.key});

  @override
  State<LoginSuccessDialog> createState() => _LoginSuccessDialogState();
}

class _LoginSuccessDialogState extends State<LoginSuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 44,
                backgroundColor: Colors.green,
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 56,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Login successful!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOGIN SCREEN
// ============================================================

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
    final error = await AppStorage.login(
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AuthBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(25, 55, 25, 25),
          child: AuthCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'Assets/quiz_arena_logo.jpg',
                  height: 105,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.quiz,
                      size: 85,
                      color: scheme.primary,
                    );
                  },
                ),
                const SizedBox(height: 15),
                Text(
                  'Welcome Back!',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Login to continue your Quiz Arena journey',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: scheme.onSurface),
                  decoration: const InputDecoration(
                    hintText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: passwordController,
                  obscureText: hidePassword,
                  style: TextStyle(color: scheme.onSurface),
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
                const SizedBox(height: 8),
                PasswordRulesHint(password: passwordController.text),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignupScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Sign Up',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SIGNUP SCREEN
// ============================================================

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;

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
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // CHANGED: now async and saves the account on the device.
  Future<void> signup() async {
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      _showMessage('Please fill in all fields');
      return;
    }

    final passwordError = passwordRequirementError(passwordController.text);
    if (passwordError != null) {
      _showMessage(passwordError);
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      _showMessage('Passwords do not match');
      return;
    }

    // NEW: save the account (replaces the old DEMO ONLY message).
    final error = await AppStorage.register(
      nameController.text,
      emailController.text,
      passwordController.text,
    );
    if (error != null) {
      _showMessage(error);
      return;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context); // back to login
    messenger.showSnackBar(
      const SnackBar(content: Text('Account created! Please log in.')),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AuthBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(25, 55, 25, 25),
          child: AuthCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'Assets/quiz_arena_logo.jpg',
                  height: 85,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.quiz,
                      size: 75,
                      color: scheme.primary,
                    );
                  },
                ),
                const SizedBox(height: 15),
                Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 25),
                TextField(
                  controller: nameController,
                  style: TextStyle(color: scheme.onSurface),
                  decoration: const InputDecoration(
                    hintText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: scheme.onSurface),
                  decoration: const InputDecoration(
                    hintText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: passwordController,
                  obscureText: hidePassword,
                  style: TextStyle(color: scheme.onSurface),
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
                const SizedBox(height: 8),
                PasswordRulesHint(password: passwordController.text),
                const SizedBox(height: 15),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: hideConfirmPassword,
                  style: TextStyle(color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Confirm Password',
                    prefixIcon: const Icon(Icons.lock_reset),
                    suffixIcon: IconButton(
                      icon: Icon(
                        hideConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          hideConfirmPassword = !hideConfirmPassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: signup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'SIGN UP',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Already have an account? Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MAIN NAVIGATION (BOTTOM NAV BAR + ANIMATED TAB SWITCHING)
// ============================================================

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int selectedIndex = 0;
  int previousIndex = 0;

  // NEW: Track which introduction popups have already appeared.
  final Set<int> _introShown = {};

  final List<Widget> screens = const [
    HomeScreen(),
    GameTabScreen(),
    LeaderboardScreen(),
    ResultsScreen(),
  ];

  // NEW: Show introduction only on the first visit to each screen.
  void _onTabSelected(int index) {
    if (index == selectedIndex) return;

    setState(() {
      previousIndex = selectedIndex;
      selectedIndex = index;
    });

    // Leaderboard = 2, Results = 3.
    if ((index == 2 || index == 3) &&
        !_introShown.contains(index)) {

      _introShown.add(index);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showScreenIntro(index);
        }
      });
    }
  }

  // NEW: Animated human introduction popup.
  void _showScreenIntro(int index) {
    final bool isLeaderboard = index == 2;

    final String title = isLeaderboard
        ? 'Welcome to Leaderboard!'
        : 'Welcome to Your Results!';

    final String description = isLeaderboard
        ? 'Meet the top players, compare scores, and see who is leading the Quiz Arena. Keep playing to climb the rankings!'
        : 'Here you can review your previous games, check your scores, and track your performance as you improve!';

    final IconData screenIcon = isLeaderboard
        ? Icons.emoji_events
        : Icons.bar_chart;

    final Color accent = isLeaderboard
        ? Colors.amber
        : Colors.deepPurpleAccent;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 750),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 100 * (1 - value)),
                child: Transform.scale(
                  scale: 0.85 + (0.15 * value),
                  child: child,
                ),
              ),
            );
          },
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: accent.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 25,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  // ANIMATED HUMAN CHARACTER
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: -0.15,
                      end: 0.15,
                    ),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeInOut,
                    builder: (context, rotation, child) {
                      return Transform.rotate(
                        angle: rotation,
                        child: child,
                      );
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 115,
                          height: 115,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.13),
                            shape: BoxShape.circle,
                          ),
                        ),

                        Icon(
                          Icons.person_rounded,
                          size: 85,
                          color: accent,
                        ),

                        Positioned(
                          top: 8,
                          right: 0,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.5, end: 1.0),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.elasticOut,
                            builder: (context, scale, child) {
                              return Transform.scale(
                                scale: scale,
                                child: child,
                              );
                            },
                            child: const Icon(
                              Icons.waving_hand_rounded,
                              color: Colors.orange,
                              size: 35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // INTRODUCTION TITLE
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context)
                          .colorScheme.onSurface,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // INTRODUCTION DESCRIPTION
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Theme.of(context)
                          .colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // SCREEN ICON
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      screenIcon,
                      color: accent,
                      size: 35,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // CONTINUE BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'LET\'S GO!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // +1 = new tab is to the right, -1 = new tab is to the left.
    final direction =
    selectedIndex >= previousIndex ? 1.0 : -1.0;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isIncoming =
              child.key == ValueKey<int>(selectedIndex);

          final slide = Tween<Offset>(
            begin: Offset(
              isIncoming ? 0.12 * direction : -0.12 * direction,
              0,
            ),
            end: Offset.zero,
          ).animate(animation);

          final scale = Tween<double>(
            begin: 0.97,
            end: 1.0,
          ).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: slide,
              child: ScaleTransition(
                scale: scale,
                child: child,
              ),
            ),
          );
        },
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(selectedIndex),
          child: screens[selectedIndex],
        ),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _onTabSelected,
        backgroundColor: scheme.surface,
        indicatorColor:
        scheme.primary.withValues(alpha: 0.15),
        animationDuration: const Duration(milliseconds: 400),
        destinations: [
          _navDestination(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home,
            label: 'Home',
          ),
          _navDestination(
            icon: Icons.sports_esports_outlined,
            selectedIcon: Icons.sports_esports,
            label: 'Game',
          ),
          _navDestination(
            icon: Icons.emoji_events_outlined,
            selectedIcon: Icons.emoji_events,
            label: 'Leaderboard',
          ),
          _navDestination(
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart,
            label: 'Results',
          ),
        ],
      ),
    );
  }

  /// Nav destination whose selected icon pops with a small bounce.
  NavigationDestination _navDestination({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    return NavigationDestination(
      icon: Icon(icon),
      selectedIcon: TweenAnimationBuilder<double>(
        key: ValueKey('nav_$label$selectedIndex'),
        tween: Tween(begin: 0.6, end: 1.0),
        duration: const Duration(milliseconds: 450),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: child,
          );
        },
        child: Icon(selectedIcon),
      ),
      label: label,
    );
  }
}


// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openGameMode(BuildContext context, String mode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameSetupScreen(modeName: mode),
      ),
    );
  }

  Widget _gameModeCard(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required Color accent,
      }) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _openGameMode(context, title),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accent.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accent, size: 32),
            const SizedBox(height: 15),
            Text(
              title,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        // CHANGED: theme toggle + NEW logout button.
        actions: [
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AppStorage.logout();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QUIZ ARENA',
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // CHANGED: shows the saved user's name.
                        Text(
                          'Welcome back, ${LeaderboardStore.currentPlayer}!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Ready to test your knowledge?',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: scheme.primary,
                    child: Icon(
                      Icons.person,
                      color: scheme.onPrimary,
                      size: 30,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // DAILY CHALLENGE
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF7028E4),
                      Color(0xFF3F1D8B),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.bolt, color: Colors.amber, size: 25),
                        SizedBox(width: 8),
                        Text(
                          'DAILY CHALLENGE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Challenge Yourself!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Complete today’s quiz and earn rewards.',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => _openGameMode(context, 'Daily Challenge'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF5422A8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 25,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'PLAY NOW',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // CURRENT STREAK
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.orangeAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_fire_department,
                        color: Colors.orangeAccent,
                        size: 35,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CURRENT STREAK',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '5 Days 🔥',
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Keep playing every day!',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              Text(
                'Choose Your Game Mode',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Select how you want to play.',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),

              // GAME MODES
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                childAspectRatio: 1.05,
                children: [
                  _gameModeCard(
                    context,
                    title: 'Solo',
                    subtitle: 'Play on your own',
                    icon: Icons.person,
                    accent: Colors.blueAccent,
                  ),
                  _gameModeCard(
                    context,
                    title: 'Pass & Play',
                    subtitle: 'Play with friends',
                    icon: Icons.people,
                    accent: Colors.orangeAccent,
                  ),
                  _gameModeCard(
                    context,
                    title: 'Challenge a Friend',
                    subtitle: 'Compete with others',
                    icon: Icons.sports_esports,
                    accent: Colors.pinkAccent,
                  ),
                  _gameModeCard(
                    context,
                    title: 'Custom Pack',
                    subtitle: 'Create your own quiz',
                    icon: Icons.library_books,
                    accent: Colors.green,
                  ),
                ],
              ),

              const SizedBox(height: 25),
              Center(
                child: Text(
                  'QUIZ ARENA • PLAY. LEARN. WIN.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// GAME TAB SCREEN
// ============================================================

class GameTabScreen extends StatelessWidget {
  const GameTabScreen({super.key});

  void openSetup(BuildContext context, String mode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameSetupScreen(modeName: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final modes = [
      ('Solo', Icons.person, 'Play by yourself'),
      ('Pass & Play', Icons.people, 'Play with friends'),
      ('Multiplayer', Icons.groups, 'Challenge other players'),
      ('Daily Challenge', Icons.bolt, 'Play today’s challenge'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Game'),
        actions: const [ThemeToggleButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Choose Your Game',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select a mode to start playing.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 25),
          // Each card fades/slides in one after another.
          ...List.generate(modes.length, (i) {
            final mode = modes[i];

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 350 + i * 120),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 24 * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Card(
                color: scheme.surface,
                margin: const EdgeInsets.only(bottom: 14),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(15),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: 0.15),
                    child: Icon(mode.$2, color: scheme.primary),
                  ),
                  title: Text(
                    mode.$1,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(mode.$3),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => openSetup(context, mode.$1),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ============================================================
// LEADERBOARD SCREEN
// ============================================================

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<LeaderboardEntry>>(
        valueListenable: LeaderboardStore.entries,
        builder: (context, entries, _) {
          // Players exist -> animated leaderboard
          if (entries.isNotEmpty) return const LeaderboardScreen2();

          // Nobody has played yet -> your existing screen
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Leaderboard'),
              actions: const [ThemeToggleButton()],
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: const Icon(
                      Icons.emoji_events,
                      size: 85,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Leaderboard',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Top players and their scores will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        });
  }
}

// ============================================================
// RESULTS SCREEN
// ============================================================

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<GameResult>>(
        valueListenable: ResultsStore.results,
        builder: (context, results, _) {
          if (results.isNotEmpty) return const Resultsscreen2();

          // Users without results -> your existing screen
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Results'),
              actions: const [ThemeToggleButton()],
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Icon(
                      Icons.analytics_outlined,
                      size: 85,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your Results',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your previous games and scores will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        });
  }
}

// ============================================================
// GAME SETUP - CATEGORY API
// ============================================================

class CategoryApi {
  // Replace this with your real backend endpoint.
  // Example: http://10.0.2.2:5000/api/categories (Android emulator)
  static const String apiUrl = 'https://your-api.com/categories';

  static Future<List<String>> fetchCategories() async {
    final response = await http.get(Uri.parse(apiUrl));

    if (response.statusCode != 200) {
      throw Exception('Failed to load categories (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);

    final List<dynamic> items;
    if (decoded is List) {
      items = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['categories'] is List) {
      items = decoded['categories'] as List<dynamic>;
    } else {
      throw Exception('Unexpected categories API response');
    }

    return items
        .map<String>((item) {
      if (item is String) return item;

      if (item is Map<String, dynamic>) {
        final name = item['name'] ?? item['category'] ?? item['title'];
        if (name != null) return name.toString();
      }

      return item.toString();
    })
        .where((name) => name.trim().isNotEmpty)
        .toList();
  }
}

// ============================================================
// GAME SETUP SCREEN
// ============================================================

class GameSetupScreen extends StatefulWidget {
  final String modeName;

  const GameSetupScreen({
    super.key,
    required this.modeName,
  });

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  List<String> categories = [];
  String? selectedCategory;
  String selectedDifficulty = 'Medium';
  int numberOfQuestions = 10;

  bool isLoading = true;
  String? errorMessage;

  final List<TextEditingController> playerControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  bool get isPassAndPlay => widget.modeName == 'Pass & Play';

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final result = await CategoryApi.fetchCategories();

      if (!mounted) return;

      setState(() {
        categories = result;
        selectedCategory = categories.isNotEmpty ? categories.first : null;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        categories = [
          'General Knowledge',
          'Science',
          'Sports',
          'History',
        ];
        selectedCategory = categories.first;
        isLoading = false;
        errorMessage = null;
      });
    }
  }

  void addPlayer() {
    if (playerControllers.length >= 4) return;

    setState(() {
      playerControllers.add(TextEditingController());
    });
  }

  void removePlayer(int index) {
    if (playerControllers.length <= 2) return;

    setState(() {
      playerControllers[index].dispose();
      playerControllers.removeAt(index);
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void startGame() {
    if (selectedCategory == null) {
      showMessage('Please select a category');
      return;
    }

    final List<String> playerNames;

    if (isPassAndPlay) {
      playerNames =
          playerControllers.map((controller) => controller.text.trim()).toList();

      if (playerNames.any((name) => name.isEmpty)) {
        showMessage('Please enter all player names');
        return;
      }
    } else {
      playerNames = [];
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameModeScreen(
          modeName: widget.modeName,
          category: selectedCategory,
          difficulty: selectedDifficulty,
          questionCount: numberOfQuestions,
          playerNames: playerNames,
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in playerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Game Setup'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Customize Your Game',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose your preferences before starting.',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 28),

              _setupLabel('GAME MODE'),
              _setupCard(
                child: Row(
                  children: [
                    Icon(Icons.sports_esports, color: scheme.primary, size: 30),
                    const SizedBox(width: 15),
                    Text(
                      widget.modeName,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              _setupLabel('CATEGORY'),
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (errorMessage != null)
                _setupCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(errorMessage!, style: TextStyle(color: scheme.error)),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            isLoading = true;
                            errorMessage = null;
                          });
                          loadCategories();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (categories.isEmpty)
                  _setupCard(
                    child: const Text('No categories available from the API.'),
                  )
                else
                  _setupCard(
                    child: DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      hint: const Text('Select Category'),
                      items: categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => selectedCategory = value);
                      },
                    ),
                  ),
              const SizedBox(height: 22),

              _setupLabel('DIFFICULTY'),
              Row(
                children: [
                  _difficultyButton('Easy', Colors.green),
                  const SizedBox(width: 10),
                  _difficultyButton('Medium', Colors.orange),
                  const SizedBox(width: 10),
                  _difficultyButton('Hard', Colors.red),
                ],
              ),
              const SizedBox(height: 22),

              _setupLabel('NUMBER OF QUESTIONS'),
              _setupCard(
                child: DropdownButtonFormField<int>(
                  value: numberOfQuestions,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    prefixIcon: Icon(Icons.quiz_outlined),
                  ),
                  items: [5, 10, 15, 20, 25, 30].map((number) {
                    return DropdownMenuItem<int>(
                      value: number,
                      child: Text('$number Questions'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => numberOfQuestions = value);
                    }
                  },
                ),
              ),

              if (isPassAndPlay) ...[
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _setupLabel('PLAYER NAMES'),
                    Text(
                      '${playerControllers.length}/4 Players',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Enter the names of 2–4 players.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                ...List.generate(playerControllers.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _setupCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: scheme.primary,
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: scheme.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: playerControllers[index],
                              decoration: InputDecoration(
                                hintText: 'Player ${index + 1} Name',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          if (playerControllers.length > 2)
                            IconButton(
                              onPressed: () => removePlayer(index),
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.red,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
                if (playerControllers.length < 4)
                  OutlinedButton.icon(
                    onPressed: addPlayer,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Player'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.primary,
                    ),
                  ),
              ],

              const SizedBox(height: 35),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: isLoading || categories.isEmpty ? null : startGame,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text(
                    'START GAME',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _setupLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _setupCard({required Widget child}) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _difficultyButton(String difficulty, Color color) {
    final selected = selectedDifficulty == difficulty;
    final scheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => selectedDifficulty = difficulty);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.18) : scheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              difficulty,
              style: TextStyle(
                color: selected ? color : scheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// GAME MODE PLACEHOLDER SCREEN
// ============================================================

class GameModeScreen extends StatelessWidget {
  final String modeName;
  final String? category;
  final String? difficulty;
  final int? questionCount;
  final List<String> playerNames;

  const GameModeScreen({
    super.key,
    required this.modeName,
    this.category,
    this.difficulty,
    this.questionCount,
    this.playerNames = const [],
  });

  // Temporary questions for testing.
  // Replace these with questions loaded from your API.
  List<QuizQuestion> get demoQuestions => const [
    QuizQuestion(
      question: 'What is Flutter?',
      options: [
        'A programming language',
        'A UI framework',
        'A database',
        'An operating system',
      ],
      correctAnswerIndex: 1,
    ),
    QuizQuestion(
      question: 'Which language is used in Flutter?',
      options: [
        'Python',
        'Java',
        'Dart',
        'C++',
      ],
      correctAnswerIndex: 2,
    ),
    QuizQuestion(
      question: 'Which widget is used for a vertical layout?',
      options: [
        'Row',
        'Stack',
        'Container',
        'Column',
      ],
      correctAnswerIndex: 3,
    ),
  ];

  void _startGame(BuildContext context) {
    if (demoQuestions.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          questions: demoQuestions,
          modeName: modeName,
          category: category ?? 'General',
          difficulty: difficulty ?? 'Medium',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(modeName),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 25),
              Icon(
                Icons.sports_esports,
                color: scheme.primary,
                size: 75,
              ),
              const SizedBox(height: 20),
              Text(
                modeName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Get ready to play!',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 30),

              // GAME INFORMATION
              _infoCard(
                context,
                icon: Icons.category,
                title: 'Category',
                value: category ?? 'Not selected',
              ),
              _infoCard(
                context,
                icon: Icons.signal_cellular_alt,
                title: 'Difficulty',
                value: difficulty ?? 'Not selected',
              ),
              _infoCard(
                context,
                icon: Icons.quiz,
                title: 'Number of Questions',
                value: '${questionCount ?? demoQuestions.length}',
              ),
              if (playerNames.isNotEmpty)
                _infoCard(
                  context,
                  icon: Icons.people,
                  title: 'Players',
                  value: playerNames.join(', '),
                ),

              const SizedBox(height: 30),

              // START GAME
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: () => _startGame(context),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text(
                    'START GAME',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String value,
      }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// QUESTION MODEL
// ============================================================

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctAnswerIndex;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
  });
}

// ============================================================
// QUESTION SCREEN
// ============================================================

class QuestionScreen extends StatefulWidget {
  final List<QuizQuestion> questions;
  final String modeName;
  final String category;
  final String difficulty;
  const QuestionScreen({
    super.key,
    required this.questions,
    this.modeName = 'Solo',
    this.category = 'General',
    this.difficulty = 'Medium',
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const int questionDuration = 20;

  Timer? _timer;

  int currentQuestionIndex = 0;
  int secondsLeft = questionDuration;
  int score = 0;

  bool usedFiftyFifty = false;
  bool usedSkip = false;
  bool isAnswered = false;
  bool isCompleted = false;

  int? selectedAnswerIndex;

  Set<int> hiddenOptions = {};

  QuizQuestion get currentQuestion => widget.questions[currentQuestionIndex];

  @override
  void initState() {
    super.initState();

    if (widget.questions.isNotEmpty) {
      _startTimer();
    } else {
      isCompleted = true;
    }
  }

  // ==========================================================
  // COUNTDOWN TIMER
  // ==========================================================

  void _startTimer() {
    _timer?.cancel();

    secondsLeft = questionDuration;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted || isAnswered || isCompleted) {
          timer.cancel();
          return;
        }

        if (secondsLeft > 0) {
          setState(() {
            secondsLeft--;
          });
        } else {
          timer.cancel();
          _timeOut();
        }
      },
    );
  }

  void _timeOut() {
    if (isAnswered || isCompleted) return;

    setState(() {
      isAnswered = true;
      selectedAnswerIndex = -1;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _nextQuestion();
      }
    });
  }

  // ==========================================================
  // SELECT ANSWER
  // ==========================================================

  void _selectAnswer(int index) {
    if (isAnswered || hiddenOptions.contains(index)) return;

    _timer?.cancel();

    setState(() {
      selectedAnswerIndex = index;
      isAnswered = true;

      if (index == currentQuestion.correctAnswerIndex) {
        score += 10;
      }
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _nextQuestion();
      }
    });
  }

  // ==========================================================
  // 50 / 50 LIFELINE
  // ==========================================================

  void _useFiftyFifty() {
    if (usedFiftyFifty || isAnswered || isCompleted) return;

    final correctIndex = currentQuestion.correctAnswerIndex;

    final wrongIndexes = List.generate(4, (i) => i)
        .where((i) => i != correctIndex)
        .toList();

    wrongIndexes.shuffle();

    setState(() {
      usedFiftyFifty = true;

      // Remove two incorrect options.
      hiddenOptions = wrongIndexes.take(2).toSet();
    });
  }

  // ==========================================================
  // SKIP LIFELINE
  // ==========================================================

  void _useSkip() {
    if (usedSkip || isAnswered || isCompleted) return;

    setState(() {
      usedSkip = true;
    });

    _nextQuestion();
  }

  // ==========================================================
  // NEXT QUESTION
  // ==========================================================

  void _nextQuestion() {
    _timer?.cancel();

    if (!mounted) return;

    if (currentQuestionIndex < widget.questions.length - 1) {
      setState(() {
        currentQuestionIndex++;

        secondsLeft = questionDuration;
        isAnswered = false;
        selectedAnswerIndex = null;
        hiddenOptions = {};
      });

      _startTimer();
    } else {
      // Saved automatically to the device by AppStorage listeners.
      ResultsStore.add(
        GameResult(
          mode: widget.modeName,
          category: widget.category,
          difficulty: widget.difficulty,
          score: score,
          correct: score ~/ 10, // 10 points per correct answer
          total: widget.questions.length,
          date: DateTime.now(),
        ),
      );

      LeaderboardStore.addScore(LeaderboardStore.currentPlayer, score);



      setState(() {
        isCompleted = true;
      });
    }
  }

  // ==========================================================
  // ANSWER COLOR
  // ==========================================================

  Color _answerColor(int index, ColorScheme scheme) {
    if (!isAnswered) {
      return scheme.surface;
    }

    if (index == currentQuestion.correctAnswerIndex) {
      return Colors.green.withValues(alpha: 0.18);
    }

    if (index == selectedAnswerIndex) {
      return Colors.red.withValues(alpha: 0.18);
    }

    return scheme.surface;
  }

  Color _answerBorderColor(int index, ColorScheme scheme) {
    if (!isAnswered) {
      return index == selectedAnswerIndex
          ? scheme.primary
          : scheme.outlineVariant;
    }

    if (index == currentQuestion.correctAnswerIndex) {
      return Colors.green;
    }

    if (index == selectedAnswerIndex) {
      return Colors.red;
    }

    return scheme.outlineVariant;
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Quiz Arena',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: isCompleted
            ? _buildResultScreen(scheme)
            : _buildQuestionScreen(scheme),
      ),
    );
  }

  // ==========================================================
  // QUESTION UI
  // ==========================================================

  Widget _buildQuestionScreen(ColorScheme scheme) {
    final progress = secondsLeft / questionDuration;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // QUESTION NUMBER AND SCORE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentQuestionIndex + 1}/${widget.questions.length}',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.stars_rounded, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Score: $score',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // QUESTION PROGRESS
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (currentQuestionIndex + 1) / widget.questions.length,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
            ),
          ),

          const SizedBox(height: 25),

          // COUNTDOWN TIMER
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: secondsLeft <= 5
                    ? Colors.red.withValues(alpha: 0.15)
                    : scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: secondsLeft <= 5 ? Colors.red : scheme.primary,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: secondsLeft <= 5 ? Colors.red : scheme.primary,
                    size: 25,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$secondsLeft sec',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: secondsLeft <= 5 ? Colors.red : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          // TIMER PROGRESS
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(currentQuestionIndex),
              tween: Tween(begin: 1, end: progress),
              duration: const Duration(milliseconds: 400),
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    secondsLeft <= 5 ? Colors.red : scheme.primary,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 30),

          // QUESTION CARD WITH ANIMATION
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.15, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Container(
              key: ValueKey(currentQuestionIndex),
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: scheme.primary,
                    size: 38,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    currentQuestion.question,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          // ANSWER OPTIONS
          ...List.generate(4, (index) {
            if (hiddenOptions.contains(index)) {
              return const SizedBox(height: 0);
            }

            final labels = ['A', 'B', 'C', 'D'];

            final isCorrect = index == currentQuestion.correctAnswerIndex;
            final isSelected = index == selectedAnswerIndex;

            return Padding(
              key: ValueKey('question_${currentQuestionIndex}_option_$index'),
              padding: const EdgeInsets.only(bottom: 13),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: _answerColor(index, scheme),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _answerBorderColor(index, scheme),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _selectAnswer(index),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: isAnswered && isCorrect
                              ? Colors.green
                              : isAnswered && isSelected
                              ? Colors.red
                              : scheme.primary.withValues(alpha: 0.15),
                          child: Text(
                            labels[index],
                            style: TextStyle(
                              color: isAnswered && (isCorrect || isSelected)
                                  ? Colors.white
                                  : scheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            currentQuestion.options[index],
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isAnswered && isCorrect)
                          const Icon(Icons.check_circle, color: Colors.green),
                        if (isAnswered && isSelected && !isCorrect)
                          const Icon(Icons.cancel, color: Colors.red),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          // ANSWER FEEDBACK
          if (isAnswered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text(
                  selectedAnswerIndex == -1
                      ? 'Time is up!'
                      : selectedAnswerIndex ==
                      currentQuestion.correctAnswerIndex
                      ? 'Correct answer! +10 points'
                      : 'Incorrect answer!',
                  style: TextStyle(
                    color: selectedAnswerIndex ==
                        currentQuestion.correctAnswerIndex
                        ? Colors.green
                        : Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 25),

          // LIFELINES
          Text(
            'LIFELINES',
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 1.3,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _buildLifeline(
                  icon: Icons.filter_2,
                  title: '50 / 50',
                  subtitle: 'Remove 2 answers',
                  used: usedFiftyFifty,
                  onTap: _useFiftyFifty,
                  scheme: scheme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildLifeline(
                  icon: Icons.skip_next_rounded,
                  title: 'Skip',
                  subtitle: 'Next question',
                  used: usedSkip,
                  onTap: _useSkip,
                  scheme: scheme,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }

  // ==========================================================
  // LIFELINE BUTTON
  // ==========================================================

  Widget _buildLifeline({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool used,
    required VoidCallback onTap,
    required ColorScheme scheme,
  }) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: used ? 0.4 : 1,
      child: InkWell(
        onTap: used || isAnswered ? null : onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(icon, color: scheme.primary, size: 27),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                used ? 'Already used' : subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // RESULT SCREEN
  // ==========================================================

  Widget _buildResultScreen(ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: Colors.amber,
              size: 100,
            ),
            const SizedBox(height: 25),
            Text(
              'Quiz Completed!',
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Your final score',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score.toDouble()),
              duration: const Duration(milliseconds: 1200),
              builder: (context, value, child) {
                return Text(
                  '${value.toInt()}',
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Return all the way to the main screen with the bottom nav bar.
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                icon: const Icon(Icons.home),
                label: const Text('BACK TO HOME'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// RESULTS MODEL + STORE
// ============================================================

class GameResult {
  final String mode;
  final String category;
  final String difficulty;
  final int score;
  final int correct;
  final int total;
  final DateTime date;

  const GameResult({
    required this.mode,
    required this.category,
    required this.difficulty,
    required this.score,
    required this.correct,
    required this.total,
    required this.date,
  });

  double get accuracy => total == 0 ? 0 : correct / total;

  // NEW: JSON conversion so results can be saved on the device.
  Map<String, dynamic> toJson() => {
    'mode': mode,
    'category': category,
    'difficulty': difficulty,
    'score': score,
    'correct': correct,
    'total': total,
    'date': date.toIso8601String(),
  };

  factory GameResult.fromJson(Map<String, dynamic> j) => GameResult(
    mode: j['mode'],
    category: j['category'],
    difficulty: j['difficulty'],
    score: j['score'],
    correct: j['correct'],
    total: j['total'],
    date: DateTime.parse(j['date']),
  );
}

class ResultsStore {
  static final ValueNotifier<List<GameResult>> results =
  ValueNotifier<List<GameResult>>([]);

  static void add(GameResult r) => results.value = [r, ...results.value];
}

class Resultsscreen2 extends StatefulWidget {
  const Resultsscreen2({super.key});

  @override
  State<Resultsscreen2> createState() => _Resultsscreen2State();
}

class _Resultsscreen2State extends State<Resultsscreen2>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  Color _difficultyColor(String d) {
    switch (d) {
      case 'Easy':
        return Colors.green;
      case 'Hard':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final results = ResultsStore.results.value;

    final totalScore = results.fold<int>(0, (s, r) => s + r.score);
    final bestScore =
    results.map((r) => r.score).reduce((a, b) => a > b ? a : b);
    final avgAccuracy =
        results.fold<double>(0, (s, r) => s + r.accuracy) / results.length;

    final headerAnim = _interval(0.0, 0.4);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ===== SUMMARY CARD =====
            AnimatedBuilder(
              animation: headerAnim,
              builder: (context, child) => Opacity(
                opacity: headerAnim.value,
                child: Transform.translate(
                  offset: Offset(0, 30 * (1 - headerAnim.value)),
                  child: child,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7028E4), Color(0xFF3F1D8B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        color: Colors.amber, size: 48),
                    const SizedBox(height: 10),
                    const Text(
                      'TOTAL SCORE',
                      style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 1.5,
                        fontSize: 12,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final v = Curves.easeOut
                            .transform((_controller.value / 0.6).clamp(0, 1));
                        return Text(
                          '${(totalScore * v).round()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _statBox('Games', '${results.length}'),
                        _statBox('Best', '$bestScore'),
                        _statBox('Accuracy',
                            '${(avgAccuracy * 100).round()}%'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),
            Text(
              'GAME HISTORY',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),

            // ===== HISTORY LIST (staggered) =====
            ...List.generate(results.length, (i) {
              final r = results[i];
              final start = (0.25 + i * 0.08).clamp(0.0, 0.65);
              final end = (start + 0.35).clamp(0.0, 1.0);
              final anim = _interval(start, end);
              final color = _difficultyColor(r.difficulty);

              return AnimatedBuilder(
                animation: anim,
                builder: (context, child) => Opacity(
                  opacity: anim.value,
                  child: Transform.translate(
                    offset: Offset(40 * (1 - anim.value), 0),
                    child: child,
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: color.withValues(alpha: 0.15),
                            child: Text(
                              '${(r.accuracy * 100).round()}%',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r.category} • ${r.mode}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${r.difficulty} • ${r.correct}/${r.total} correct • '
                                      '${r.date.day}/${r.date.month}/${r.date.year}',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${r.score} pts',
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: r.accuracy * anim.value,
                          minHeight: 7,
                          backgroundColor: scheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LEADERBOARD MODEL + STORE
// ============================================================

class LeaderboardEntry {
  final String name;
  final int score;
  final int games;

  const LeaderboardEntry({
    required this.name,
    required this.score,
    this.games = 1,
  });

  // NEW: JSON conversion so the leaderboard can be saved on the device.
  Map<String, dynamic> toJson() =>
      {'name': name, 'score': score, 'games': games};

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
    name: j['name'],
    score: j['score'],
    games: j['games'] ?? 1,
  );
}

class LeaderboardStore {
  /// Default name when nobody is logged in.
  static const String defaultPlayer = 'Huss';

  /// Name used for the logged-in player.
  static String currentPlayer = defaultPlayer;

  static final ValueNotifier<List<LeaderboardEntry>> entries =
  ValueNotifier<List<LeaderboardEntry>>([]);

  /// Adds points to a player's total (creates the player if new).
  static void addScore(String name, int score) {
    final list = [...entries.value];
    final i = list.indexWhere((e) => e.name == name);

    if (i == -1) {
      list.add(LeaderboardEntry(name: name, score: score));
    } else {
      final old = list[i];
      list[i] = LeaderboardEntry(
        name: name,
        score: old.score + score,
        games: old.games + 1,
      );
    }

    list.sort((a, b) => b.score.compareTo(a.score));
    entries.value = list;
  }
}

class LeaderboardScreen2 extends StatefulWidget {
  const LeaderboardScreen2({super.key});

  @override
  State<LeaderboardScreen2> createState() => _LeaderboardScreen2State();
}

class _LeaderboardScreen2State extends State<LeaderboardScreen2>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  Color _medalColor(int rank) {
    switch (rank) {
      case 0:
        return Colors.amber;
      case 1:
        return const Color(0xFFB0B7C3);
      default:
        return const Color(0xFFCD7F32);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final entries = [...LeaderboardStore.entries.value]
      ..sort((a, b) => b.score.compareTo(a.score));

    final rest = entries.length > 3 ? entries.sublist(3) : <LeaderboardEntry>[];

    // Podium order: 2nd, 1st, 3rd
    const podiumOrder = [1, 0, 2];
    const podiumHeights = {0: 130.0, 1: 100.0, 2: 80.0};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ===== PODIUM =====
            Container(
              padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF7028E4), Color(0xFF3F1D8B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: podiumOrder.map((rank) {
                  if (rank >= entries.length) {
                    return const Expanded(child: SizedBox.shrink());
                  }

                  final e = entries[rank];
                  final anim = _interval(0.0 + rank * 0.12, 0.5 + rank * 0.12);
                  final color = _medalColor(rank);
                  final isMe = e.name == LeaderboardStore.currentPlayer;

                  return Expanded(
                    child: AnimatedBuilder(
                      animation: anim,
                      builder: (context, _) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (rank == 0)
                              Transform.scale(
                                scale: anim.value,
                                child: const Icon(
                                  Icons.workspace_premium,
                                  color: Colors.amber,
                                  size: 30,
                                ),
                              ),
                            Opacity(
                              opacity: anim.value,
                              child: CircleAvatar(
                                radius: rank == 0 ? 32 : 26,
                                backgroundColor: color,
                                child: Text(
                                  e.name.isEmpty
                                      ? '?'
                                      : e.name[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${(e.score * anim.value).round()} pts',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: podiumHeights[rank]! * anim.value,
                              width: double.infinity,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.85),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                              ),
                              alignment: Alignment.topCenter,
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                '${rank + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            if (rest.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(
                'OTHER PLAYERS',
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.3,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
            ],

            // ===== RANKS 4+ (staggered) =====
            ...List.generate(rest.length, (i) {
              final e = rest[i];
              final rank = i + 4;
              final start = (0.4 + i * 0.07).clamp(0.0, 0.65);
              final end = (start + 0.35).clamp(0.0, 1.0);
              final anim = _interval(start, end);
              final isMe = e.name == LeaderboardStore.currentPlayer;

              return AnimatedBuilder(
                animation: anim,
                builder: (context, child) => Opacity(
                  opacity: anim.value,
                  child: Transform.translate(
                    offset: Offset(40 * (1 - anim.value), 0),
                    child: child,
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isMe
                        ? scheme.primary.withValues(alpha: 0.12)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isMe ? scheme.primary : scheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '$rank',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.primary.withValues(alpha: 0.15),
                        child: Text(
                          e.name.isEmpty ? '?' : e.name[0].toUpperCase(),
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe ? '${e.name} (me)' : e.name,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${e.games} ${e.games == 1 ? 'game' : 'games'}',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${e.score} pts',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// NEW: LOCAL STORAGE (accounts, results, leaderboard)
// ============================================================

class AppStorage {
  static late SharedPreferences _prefs;
  static String? currentEmail;

  /// Call once before runApp.
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    // Global leaderboard (shared by all accounts on this device)
    final lb = _prefs.getString('leaderboard');
    if (lb != null) {
      LeaderboardStore.entries.value = (jsonDecode(lb) as List)
          .map((e) => LeaderboardEntry.fromJson(e))
          .toList();
    }

    // Restore the logged-in user, if any
    currentEmail = _prefs.getString('current_email');
    if (currentEmail != null) _loadSession(currentEmail!);

    // Auto-save whenever the data changes (no other code needs edits)
    ResultsStore.results.addListener(_saveResults);
    LeaderboardStore.entries.addListener(_saveLeaderboard);
  }

  // ---------- accounts ----------

  static String _hash(String email, String password) =>
      sha256.convert(utf8.encode('$email:$password')).toString();

  static Map<String, dynamic> _users() {
    final raw = _prefs.getString('users');
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw));
  }

  /// Returns an error message, or null on success.
  static Future<String?> register(
      String name, String email, String password) async {
    email = email.trim().toLowerCase();
    final users = _users();

    if (users.containsKey(email)) {
      return 'An account with this email already exists';
    }

    users[email] = {'name': name.trim(), 'hash': _hash(email, password)};
    await _prefs.setString('users', jsonEncode(users));
    return null;
  }

  /// Returns an error message, or null on success.
  static Future<String?> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final user = _users()[email];

    if (user == null || user['hash'] != _hash(email, password)) {
      return 'Wrong email or password';
    }

    currentEmail = email;
    await _prefs.setString('current_email', email);
    _loadSession(email);
    return null;
  }

  static Future<void> logout() async {
    currentEmail = null;
    await _prefs.remove('current_email');
    ResultsStore.results.value = [];
    LeaderboardStore.currentPlayer = LeaderboardStore.defaultPlayer;
  }

  // ---------- per-user data ----------

  static void _loadSession(String email) {
    final user = _users()[email];
    LeaderboardStore.currentPlayer =
        user?['name'] ?? LeaderboardStore.defaultPlayer;

    final raw = _prefs.getString('results_$email');
    ResultsStore.results.value = raw == null
        ? []
        : (jsonDecode(raw) as List).map((e) => GameResult.fromJson(e)).toList();
  }

  static void _saveResults() {
    if (currentEmail == null) return;
    _prefs.setString(
      'results_$currentEmail',
      jsonEncode(ResultsStore.results.value.map((r) => r.toJson()).toList()),
    );
  }

  static void _saveLeaderboard() {
    _prefs.setString(
      'leaderboard',
      jsonEncode(LeaderboardStore.entries.value.map((e) => e.toJson()).toList()),
    );
  }
}