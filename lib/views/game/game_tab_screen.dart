import 'package:flutter/material.dart';
import 'package:quiz_arena/views/game/game_setup_screen.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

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
