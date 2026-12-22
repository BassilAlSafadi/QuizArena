import 'package:flutter/material.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/views/navigation.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

class GameTabScreen extends StatelessWidget {
  const GameTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    const modes = [
      (QuizSetup.solo, Icons.person, 'Play by yourself'),
      (QuizSetup.passAndPlay, Icons.people, '2-4 players take turns'),
      (QuizSetup.challenge, Icons.groups, 'Send the same questions to a friend'),
      (QuizSetup.daily, Icons.bolt, 'Play today’s challenge'),
      (QuizSetup.customPack, Icons.library_books, 'Create, share and play packs'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Game'),
        actions: const [VoiceCommandButton(), ThemeToggleButton()],
      ),
      body: PageBody(
        children: [
          Text('Choose Your Game', style: context.text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text('Select a mode to start playing.', style: context.text.bodySmall),
          const SizedBox(height: AppSpacing.xl),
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
                child: ListTile(
                  contentPadding: const EdgeInsets.all(AppSpacing.m),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: 0.15),
                    child: Icon(mode.$2, color: scheme.primary),
                  ),
                  title: Text(mode.$1, style: context.text.titleMedium),
                  subtitle: Text(mode.$3),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => openMode(context, mode.$1),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
