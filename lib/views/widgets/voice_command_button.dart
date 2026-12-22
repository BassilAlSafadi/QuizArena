import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/core/utils/voice_command_parser.dart';
import 'package:quiz_arena/views/navigation.dart';

/// Microphone button of the main screens: say "leaderboard", "solo",
/// "dark mode", "go back"...
class VoiceCommandButton extends StatelessWidget {
  /// Lets a screen handle a command itself; return true when it did.
  final bool Function(VoiceCommand command)? onCommand;

  const VoiceCommandButton({super.key, this.onCommand});

  Future<void> _listen(BuildContext context) async {
    final voice = context.read<VoiceService>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(
      content: Text('Listening... say a command, e.g. "leaderboard"'),
      duration: Duration(seconds: 3),
    ));

    String? heard;
    try {
      heard = await voice.listenOnce();
    } catch (_) {
      heard = null;
    }
    if (!context.mounted) return;
    messenger.hideCurrentSnackBar();

    final command = heard == null ? null : parseVoiceCommand(heard);
    if (command == null) {
      messenger.showSnackBar(SnackBar(
        content: Text(heard == null
            ? 'No command heard'
            : '"$heard" is not a command'),
      ));
      return;
    }
    if (onCommand?.call(command) ?? false) return;
    runVoiceCommand(context, command);
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Voice command',
        icon: const Icon(Icons.mic_none),
        onPressed: () => _listen(context),
      );
}
