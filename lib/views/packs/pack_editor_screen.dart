import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';

/// Creates a question pack or edits an existing one.
class PackEditorScreen extends StatefulWidget {
  final QuestionPack? pack;
  const PackEditorScreen({super.key, this.pack});

  @override
  State<PackEditorScreen> createState() => _PackEditorScreenState();
}

class _PackEditorScreenState extends State<PackEditorScreen> {
  late final PackRepository _packs;
  final _title = TextEditingController();
  List<QuizQuestion> _questions = [];

  @override
  void initState() {
    super.initState();
    _packs = context.read<PackRepository>();
    final pack = widget.pack;
    if (pack != null) {
      _title.text = pack.title;
      _packs.questionsOf(pack.id).then((list) {
        if (mounted) setState(() => _questions = list);
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _edit([int? index]) async {
    final result = await Navigator.push<QuizQuestion>(
      context,
      MaterialPageRoute(
        builder: (_) => QuestionEditorScreen(
            question: index == null ? null : _questions[index]),
      ),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _questions = [..._questions, result];
      } else {
        _questions = [..._questions]..[index] = result;
      }
    });
  }

  Future<void> _save() async {
    try {
      await _packs.save(id: widget.pack?.id, title: _title.text, questions: _questions);
      if (mounted) Navigator.pop(context);
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pack == null ? 'New pack' : 'Edit pack'),
        actions: const [ThemeToggleButton()],
      ),
      body: PageBody(
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(hintText: 'Pack title'),
          ),
          const SizedBox(height: AppSpacing.m),
          Text('${_questions.length} questions (a game needs 5 to 50)',
              style: context.text.bodySmall),
          const SizedBox(height: AppSpacing.s),
          for (var i = 0; i < _questions.length; i++)
            Card(
              child: ListTile(
                title: Text(_questions[i].question, style: context.text.titleSmall),
                subtitle: Text(
                    'Answer: ${_questions[i].options[_questions[i].correctAnswerIndex]}'),
                onTap: () => _edit(i),
                trailing: IconButton(
                  tooltip: 'Remove question',
                  icon: Icon(Icons.delete_outline, color: context.colors.danger),
                  onPressed: () => setState(
                      () => _questions = [..._questions]..removeAt(i)),
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _edit,
            icon: const Icon(Icons.add),
            label: const Text('Add question'),
          ),
          const SizedBox(height: AppSpacing.m),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('SAVE PACK'),
          ),
        ],
      ),
    );
  }
}

/// One custom question: text, four options and the correct one.
class QuestionEditorScreen extends StatefulWidget {
  final QuizQuestion? question;
  const QuestionEditorScreen({super.key, this.question});

  @override
  State<QuestionEditorScreen> createState() => _QuestionEditorScreenState();
}

class _QuestionEditorScreenState extends State<QuestionEditorScreen> {
  late final _question = TextEditingController(text: widget.question?.question);
  late final _options = List.generate(
      4, (i) => TextEditingController(text: widget.question?.options[i]));
  late int? _correct = widget.question?.correctAnswerIndex;

  @override
  void dispose() {
    _question.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  void _done() {
    final options = [for (final c in _options) c.text.trim()];
    final error = customQuestionError(
        question: _question.text, options: options, correctIndex: _correct);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(
      context,
      QuizQuestion(
        question: _question.text.trim(),
        options: options,
        correctAnswerIndex: _correct!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Question')),
      body: PageBody(
        children: [
          TextField(
            controller: _question,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'Question text'),
          ),
          const SizedBox(height: AppSpacing.m),
          Text('Tick the correct answer.', style: context.text.bodySmall),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s),
              child: TextField(
                controller: _options[i],
                decoration: InputDecoration(
                  hintText: 'Option ${i + 1}',
                  suffixIcon: IconButton(
                    tooltip: 'Mark option ${i + 1} as correct',
                    icon: Icon(
                      _correct == i ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: _correct == i ? context.colors.success : null,
                    ),
                    onPressed: () => setState(() => _correct = i),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.l),
          ElevatedButton(onPressed: _done, child: const Text('DONE')),
        ],
      ),
    );
  }
}
