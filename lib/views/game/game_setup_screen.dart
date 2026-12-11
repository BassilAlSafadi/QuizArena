import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/views/game/game_mode_screen.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/core/utils/validators.dart';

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
      final result = (await context.read<CategoryRepository>().load())
          .map((c) => c.name)
          .toList();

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

    final countError = questionCountError(numberOfQuestions);
    if (countError != null) {
      showMessage(countError);
      return;
    }

    final List<String> playerNames;

    if (isPassAndPlay) {
      playerNames =
          playerControllers.map((controller) => controller.text.trim()).toList();

      final namesError = passAndPlayNamesError(playerNames);
      if (namesError != null) {
        showMessage(namesError);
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
                  items: [5, 10, 15, 20, 25, 30, 40, 50].map((number) {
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
