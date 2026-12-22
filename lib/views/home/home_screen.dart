import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/viewmodels/home_view_model.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/navigation.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final MatchRepository _matches;
  late final HomeViewModel _vm;

  @override
  void initState() {
    super.initState();
    _matches = context.read<MatchRepository>();
    _vm = HomeViewModel(_matches)..load();
    _matches.changes.addListener(_vm.load); // refresh after a game
  }

  @override
  void dispose() {
    _matches.changes.removeListener(_vm.load);
    _vm.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await context.read<AuthRepository>().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        actions: [
          const VoiceCommandButton(),
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => PageBody(
          maxWidth: 900,
          children: [
            _header(context),
            const SizedBox(height: AppSpacing.xl),
            _dailyChallenge(context),
            const SizedBox(height: AppSpacing.l),
            _streak(context),
            const SizedBox(height: AppSpacing.xl),
            Text('Choose Your Game Mode', style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text('Select how you want to play.', style: context.text.bodySmall),
            const SizedBox(height: AppSpacing.m),
            _modes(context),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('QUIZ ARENA', style: context.text.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Welcome back, ${AppStorage.playerName}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text('Ready to test your knowledge?', style: context.text.bodySmall),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Profile',
            onPressed: () => mainTab.value = MainTabs.profile,
            icon: const Icon(Icons.person),
          ),
        ],
      );

  Widget _dailyChallenge(BuildContext context) {
    final colors = context.colors;
    final onHero = context.text.bodyMedium?.copyWith(color: colors.onHero);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        gradient: colors.hero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt, color: colors.gold),
              const SizedBox(width: AppSpacing.xs),
              Text('DAILY CHALLENGE',
                  style: context.text.labelLarge?.copyWith(color: colors.onHero)),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          Text('Challenge Yourself!',
              style: context.text.headlineSmall?.copyWith(color: colors.onHero)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _vm.dailyDone
                ? 'Completed today. A new one arrives tomorrow.'
                : '10 questions, the same all day. One try per day.',
            style: onHero,
          ),
          const SizedBox(height: AppSpacing.l),
          ElevatedButton(
            onPressed: _vm.dailyDone ? null : () => openMode(context, QuizSetup.daily),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.onHero,
              foregroundColor: colors.heroEnd,
              disabledForegroundColor: colors.onHero,
            ),
            child: Text(_vm.dailyDone ? 'DONE' : 'PLAY NOW'),
          ),
        ],
      ),
    );
  }

  Widget _streak(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSpacing.m),
          leading: Icon(Icons.local_fire_department,
              color: context.colors.warning, size: AppSpacing.xxl),
          title: Text('CURRENT STREAK', style: context.text.bodySmall),
          subtitle: Text(
            '${_vm.streak} ${_vm.streak == 1 ? 'Day' : 'Days'}',
            style: context.text.headlineSmall,
          ),
          trailing: Text(
            _vm.streak == 0 ? 'Play to start one' : 'Keep it going!',
            style: context.text.bodySmall,
          ),
        ),
      );

  Widget _modes(BuildContext context) {
    final colors = context.colors;
    return GridView.count(
      crossAxisCount: isWide(context) ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.s,
      mainAxisSpacing: AppSpacing.s,
      childAspectRatio: 1.05,
      children: [
        _modeCard(context, QuizSetup.solo, 'Play on your own', Icons.person, colors.info),
        _modeCard(context, QuizSetup.passAndPlay, 'Play with friends', Icons.people,
            colors.warning),
        _modeCard(context, QuizSetup.challenge, 'Compete with others',
            Icons.sports_esports, colors.accent),
        _modeCard(context, QuizSetup.customPack, 'Create your own quiz',
            Icons.library_books, colors.success),
      ],
    );
  }

  Widget _modeCard(BuildContext context, String title, String subtitle,
          IconData icon, Color accent) =>
      Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          onTap: () => openMode(context, title),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: AppSpacing.xxl),
                const SizedBox(height: AppSpacing.s),
                Text(title, style: context.text.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(subtitle, style: context.text.labelSmall),
              ],
            ),
          ),
        ),
      );
}
