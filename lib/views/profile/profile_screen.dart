import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/viewmodels/profile_view_model.dart';
import 'package:quiz_arena/views/auth/login_screen.dart';
import 'package:quiz_arena/views/navigation.dart';
import 'package:quiz_arena/views/widgets/accuracy_chart.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

/// Profile, accuracy charts and settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ProfileViewModel(
        context.read<MatchRepository>(), context.read<AuthRepository>())
      ..load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _editNickname() async {
    final controller = TextEditingController(text: _vm.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nickname'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 15,
          decoration: const InputDecoration(hintText: '3 to 15 characters'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || !mounted) return;
    final error = await _vm.changeNickname(name);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? 'Nickname saved')));
    setState(() {});
  }

  Future<void> _logout() async {
    await _vm.logout();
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
        title: const Text('Profile'),
        actions: const [VoiceCommandButton(), ThemeToggleButton()],
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => PageBody(
          children: [
            _identity(context),
            const SizedBox(height: AppSpacing.l),
            ..._statistics(context),
            const SizedBox(height: AppSpacing.l),
            ..._settings(context),
          ],
        ),
      ),
    );
  }

  Widget _identity(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSpacing.m),
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(_vm.name, style: context.text.titleLarge),
          subtitle: Text(_vm.isGuest
              ? 'Guest: games stay on this device'
              : _vm.email ?? ''),
          trailing: _vm.isGuest
              ? null
              : IconButton(
                  tooltip: 'Edit nickname',
                  icon: const Icon(Icons.edit),
                  onPressed: _editNickname,
                ),
        ),
      );

  List<Widget> _statistics(BuildContext context) {
    final games = _vm.stats['games']!.toInt();
    return [
      Text('STATISTICS', style: context.text.labelMedium),
      const SizedBox(height: AppSpacing.s),
      Row(
        children: [
          _stat(context, 'Games', '$games'),
          _stat(context, 'Total score', '${_vm.stats['score']!.toInt()}'),
          _stat(context, 'Accuracy',
              '${(_vm.stats['accuracy']!.toDouble() * 100).round()}%'),
        ],
      ),
      if (_vm.matches.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.m),
        Text('Accuracy of your latest games', style: context.text.titleSmall),
        const SizedBox(height: AppSpacing.s),
        AccuracyChart(values: _vm.recentAccuracy()),
        const SizedBox(height: AppSpacing.m),
        Text('Accuracy by category', style: context.text.titleSmall),
        for (final c in _vm.accuracyByCategory().entries)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${c.key}  ${(c.value * 100).round()}%',
                    style: context.text.bodySmall),
                const SizedBox(height: AppSpacing.xxs),
                LinearProgressIndicator(value: c.value, minHeight: AppSpacing.xs),
              ],
            ),
          ),
      ],
    ];
  }

  Widget _stat(BuildContext context, String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s),
            child: Column(
              children: [
                Text(value, style: context.text.titleLarge),
                Text(label, style: context.text.bodySmall),
              ],
            ),
          ),
        ),
      );

  List<Widget> _settings(BuildContext context) {
    final voice = context.read<VoiceService>();
    return [
      Text('SETTINGS', style: context.text.labelMedium),
      const SizedBox(height: AppSpacing.s),
      ValueListenableBuilder<ThemeMode>(
        valueListenable: themeNotifier,
        builder: (context, mode, _) => SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ],
          selected: {mode},
          onSelectionChanged: (s) => themeNotifier.value = s.first,
        ),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: voice.enabled,
        builder: (context, on, _) => SwitchListTile(
          title: const Text('Read questions aloud and listen'),
          value: on,
          onChanged: (value) {
            voice.enabled.value = value;
            AppStorage.setVoiceEnabled(value);
          },
        ),
      ),
      SwitchListTile(
        title: const Text('Daily challenge reminder (18:00)'),
        value: AppStorage.dailyReminder,
        onChanged: (value) async {
          await AppStorage.setDailyReminder(value);
          if (!context.mounted) return;
          await context.read<NotificationService>().setDailyReminder(value);
          if (mounted) setState(() {});
        },
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.send),
          title: const Text('Sent and received challenges'),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => openMode(context, QuizSetup.challenge),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.library_books),
          title: const Text('Question packs'),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => openMode(context, QuizSetup.customPack),
        ),
      ),
      const SizedBox(height: AppSpacing.s),
      OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout),
        label: Text(_vm.isGuest ? 'Sign in or create an account' : 'Log out'),
      ),
    ];
  }
}
