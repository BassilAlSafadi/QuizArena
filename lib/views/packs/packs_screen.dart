import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/quiz_setup.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/viewmodels/packs_view_model.dart';
import 'package:quiz_arena/views/game/question_screen.dart';
import 'package:quiz_arena/views/packs/pack_editor_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

/// Question packs: create, edit, share and play.
class PacksScreen extends StatefulWidget {
  const PacksScreen({super.key});

  @override
  State<PacksScreen> createState() => _PacksScreenState();
}

class _PacksScreenState extends State<PacksScreen> {
  late final PackRepository _repository;
  late final PacksViewModel _vm;

  @override
  void initState() {
    super.initState();
    _repository = context.read<PackRepository>();
    _vm = PacksViewModel(_repository)
      ..load()
      ..loadShared();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openEditor([QuestionPack? pack]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => PackEditorScreen(pack: pack)));
    if (mounted) await _vm.load();
  }

  Future<void> _play(QuestionPack pack) async {
    final error = questionCountError(pack.questionCount);
    if (error != null) {
      _message('This pack has ${pack.questionCount} questions. $error.');
      return;
    }
    final questions = await _repository.questionsOf(pack.id);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          questions: questions,
          setup: QuizSetup(mode: QuizSetup.customPack, category: pack.title),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(QuestionPack pack) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${pack.title}"?'),
        content: const Text('Its questions are deleted too.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes ?? false) await _vm.delete(pack);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Question Packs'),
          actions: const [ThemeToggleButton()],
          bottom: const TabBar(tabs: [Tab(text: 'My packs'), Tab(text: 'Shared')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openEditor,
          icon: const Icon(Icons.add),
          label: const Text('New pack'),
        ),
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => TabBarView(children: [_mine(), _shared()]),
        ),
      ),
    );
  }

  Widget _mine() {
    if (_vm.mine.isEmpty) {
      return const EmptyState(
        icon: Icons.library_books,
        title: 'No packs yet',
        message: 'Create your own questions and play them offline.',
      );
    }
    return PageBody(
      children: [
        for (final pack in _vm.mine)
          Card(
            child: ListTile(
              title: Text(pack.title, style: context.text.titleSmall),
              subtitle: Text(
                  '${pack.questionCount} questions${pack.remoteId == null ? '' : ' • shared'}'),
              leading: IconButton.filled(
                tooltip: 'Play pack',
                icon: const Icon(Icons.play_arrow),
                onPressed: () => _play(pack),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) async {
                  switch (action) {
                    case 'edit':
                      await _openEditor(pack);
                    case 'share':
                      final message = await _vm.share(pack);
                      if (mounted) _message(message);
                    case 'delete':
                      await _confirmDelete(pack);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'share', child: Text('Share')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _shared() {
    if (_vm.isLoadingShared) return const Center(child: CircularProgressIndicator());
    if (_vm.sharedError != null) {
      return EmptyState(
          icon: Icons.cloud_off, title: 'Shared packs unavailable', message: _vm.sharedError!);
    }
    if (_vm.shared.isEmpty) {
      return const EmptyState(
        icon: Icons.public,
        title: 'Nothing shared yet',
        message: 'Packs shared by players appear here.',
      );
    }
    return PageBody(
      children: [
        for (final pack in _vm.shared)
          Card(
            child: ListTile(
              title: Text(pack.title, style: context.text.titleSmall),
              subtitle: Text('${pack.questions.length} questions'),
              trailing: IconButton(
                tooltip: 'Add to my packs',
                icon: const Icon(Icons.download),
                onPressed: () async {
                  final message = await _vm.import(pack);
                  if (mounted) _message(message);
                },
              ),
            ),
          ),
      ],
    );
  }
}
