import 'package:quiz_arena/data/models/difficulty_plan.dart';

/// Builds the prompt sent to Gemini. It states explicitly that every question
/// is multiple choice with EXACTLY 4 options and that difficulty must rise.
class QuizPrompt {
  QuizPrompt._();

  static String build({required String category, required List<int> levels}) {
    final n = levels.length;
    final plan = [
      for (var i = 0; i < n; i++)
        'Question ${i + 1}: difficulty ${levels[i]} (${DifficultyPlan.labels[levels[i]]})',
    ].join('\n');

    return '''
You are a trivia quiz writer. Write exactly $n multiple-choice questions about the category "$category".

Rules:
- Every question is multiple choice with EXACTLY 4 answer options.
- Exactly ONE option is correct; the other 3 are plausible but clearly wrong.
- The 4 options must be different from each other, short, and must not be "all of the above" or "none of the above".
- "correctIndex" is the zero-based index (0, 1, 2 or 3) of the correct option. Spread the correct answer over all 4 positions.
- Questions must be factual, unambiguous, in English, and all different.
- The quiz difficulty INCREASES from the first to the last question. Difficulty scale: 1 = very easy, 2 = easy, 3 = medium, 4 = hard, 5 = expert. Use this plan, in this order:
$plan

Return ONLY a JSON array of $n objects, no markdown, with this shape:
[{"question": "...", "options": ["...", "...", "...", "..."], "correctIndex": 0, "difficulty": 1}]
''';
  }

  /// Response schema so Gemini returns structured JSON with 4 options.
  static Map<String, dynamic> responseSchema() => {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'question': {'type': 'STRING'},
            'options': {
              'type': 'ARRAY',
              'items': {'type': 'STRING'},
              'minItems': 4,
              'maxItems': 4,
            },
            'correctIndex': {'type': 'INTEGER'},
            'difficulty': {'type': 'INTEGER'},
          },
          'required': ['question', 'options', 'correctIndex', 'difficulty'],
        },
      };
}
