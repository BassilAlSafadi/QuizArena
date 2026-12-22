import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/core/utils/voice_command_parser.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/viewmodels/game_setup_view_model.dart';
import 'package:quiz_arena/views/game/game_mode_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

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
  late final GameSetupViewModel _vm;
  final _friendController = TextEditingController();
  bool _findingFriend = false;

  final List<TextEditingController> playerControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  bool get isPassAndPlay => widget.modeName == QuizSetup.passAndPlay;
  bool get isChallenge => widget.modeName == QuizSetup.challenge;

  @override
  void initState() {
    super.initState();
    _vm = GameSetupViewModel(context.read<CategoryRepository>())..load();
  }

  void addPlayer() {
    if (playerControllers.length >= GameSetupViewModel.maxPlayers) return;
    setState(() => playerControllers.add(TextEditingController()));
  }

  void removePlayer(int index) {
    if (playerControllers.length <= 2) return;
    setState(() => playerControllers.removeAt(index).dispose());
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> startGame() async {
    final playerNames = isPassAndPlay
        ? playerControllers.map((c) => c.text.trim()).toList()
        : null;
    final error = _vm.error(playerNames: playerNames);
    if (error != null) {
      showMessage(error);
      return;
    }

    ({String uid, String nickname})? friend;
    if (isChallenge) {
      if (_friendController.text.trim().isEmpty) {
        showMessage('Enter your friend\'s nickname');
        return;
      }
      setState(() => _findingFriend = true);
      try {
        friend = await context
            .read<ChallengeRepository>()
            .findFriend(_friendController.text);
      } on AppException catch (e) {
        if (mounted) showMessage(e.message);
      } catch (_) {
        if (mounted) showMessage('Could not reach the server. Check your connection.');
      }
      if (!mounted) return;
      setState(() => _findingFriend = false);
      if (friend == null) return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameModeScreen(
          modeName: widget.modeName,
          category: _vm.category,
          difficulty: _vm.difficulty,
          questionCount: _vm.count,
          playerNames: playerNames ?? const [],
          friend: friend,
        ),
      ),
    );
  }

  bool _onVoiceCommand(VoiceCommand command) {
    if (command != VoiceCommand.startGame) return false;
    startGame();
    return true;
  }

  @override
  void dispose() {
    for (final controller in playerControllers) {
      controller.dispose();
    }
    _friendController.dispose();
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Game Setup'),
        actions: [
          VoiceCommandButton(onCommand: _onVoiceCommand),
          const ThemeToggleButton(),
        ],
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _buildForm(context),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final scheme = context.scheme;
    final colors = context.colors;

    return PageBody(
      children: [
        Text('Customize Your Game', style: context.text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text('Choose your preferences before starting.', style: context.text.bodySmall),
        const SizedBox(height: AppSpacing.xl),

        _label('GAME MODE'),
        Card(
          child: ListTile(
            leading: Icon(Icons.sports_esports, color: scheme.primary),
            title: Text(widget.modeName, style: context.text.titleMedium),
          ),
        ),
        const SizedBox(height: AppSpacing.s),

        if (isChallenge) ...[
          _label('FRIEND'),
          TextField(
            controller: _friendController,
            decoration: const InputDecoration(
              hintText: 'Friend\'s nickname',
              prefixIcon: Icon(Icons.person_search),
            ),
          ),
          const SizedBox(height: AppSpacing.l),
        ],

        _label('CATEGORY'),
        if (_vm.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.m),
              child: CircularProgressIndicator(),
            ),
          )
        else
          DropdownButtonFormField<String>(
            initialValue: _vm.category,
            isExpanded: true,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
            items: [
              for (final category in _vm.categories)
                DropdownMenuItem(value: category, child: Text(category)),
            ],
            onChanged: _vm.selectCategory,
          ),
        const SizedBox(height: AppSpacing.l),

        _label('DIFFICULTY'),
        Row(
          children: [
            _difficultyButton('Easy', colors.success),
            const SizedBox(width: AppSpacing.xs),
            _difficultyButton('Medium', colors.warning),
            const SizedBox(width: AppSpacing.xs),
            _difficultyButton('Hard', colors.danger),
          ],
        ),
        const SizedBox(height: AppSpacing.l),

        _label('NUMBER OF QUESTIONS'),
        DropdownButtonFormField<int>(
          initialValue: _vm.count,
          isExpanded: true,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.quiz_outlined)),
          items: [
            for (final number in GameSetupViewModel.counts)
              DropdownMenuItem(value: number, child: Text('$number Questions')),
          ],
          onChanged: (value) {
            if (value != null) _vm.selectCount(value);
          },
        ),

        if (isPassAndPlay) ..._buildPlayers(context),

        const SizedBox(height: AppSpacing.xxl),
        ElevatedButton.icon(
          onPressed: _vm.isLoading || _findingFriend ? null : startGame,
          icon: const Icon(Icons.play_arrow),
          label: const Text('START GAME'),
        ),
      ],
    );
  }

  List<Widget> _buildPlayers(BuildContext context) => [
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('PLAYER NAMES'),
            Text(
              '${playerControllers.length}/${GameSetupViewModel.maxPlayers} Players',
              style: context.text.labelLarge,
            ),
          ],
        ),
        Text('Enter the names of 2–4 players. They answer in turns.',
            style: context.text.bodySmall),
        const SizedBox(height: AppSpacing.s),
        for (var i = 0; i < playerControllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s),
            child: TextField(
              controller: playerControllers[i],
              decoration: InputDecoration(
                hintText: 'Player ${i + 1} Name',
                prefixIcon: const Icon(Icons.person_outline),
                suffixIcon: playerControllers.length > 2
                    ? IconButton(
                        tooltip: 'Remove player',
                        onPressed: () => removePlayer(i),
                        icon: Icon(Icons.remove_circle_outline,
                            color: context.colors.danger),
                      )
                    : null,
              ),
            ),
          ),
        if (playerControllers.length < GameSetupViewModel.maxPlayers)
          OutlinedButton.icon(
            onPressed: addPlayer,
            icon: const Icon(Icons.add),
            label: const Text('Add Player'),
          ),
      ];

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text(text, style: context.text.labelMedium),
      );

  Widget _difficultyButton(String difficulty, Color color) {
    final selected = _vm.difficulty == difficulty;
    return Expanded(
      child: OutlinedButton(
        onPressed: () => _vm.selectDifficulty(difficulty),
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? color.withValues(alpha: 0.18) : null,
          foregroundColor: selected ? color : context.scheme.onSurface,
          side: BorderSide(
            color: selected ? color : context.scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Text(difficulty),
      ),
    );
  }
}
