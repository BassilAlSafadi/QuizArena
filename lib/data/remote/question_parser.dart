import 'dart:convert';

import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

/// Turns raw API payloads into validated [QuizQuestion]s (model layer).
class QuestionParser {
  QuestionParser._();

  /// Parses the text Gemini returned. Questions are validated and put in
  /// non-decreasing difficulty order. Throws [ParseException] if invalid or if
  /// fewer than [expected] questions came back.
  static List<QuizQuestion> fromGeminiText(String text, int expected) {
    var t = text.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '').replaceFirst(RegExp(r'```$'), '').trim();
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(t);
    } on FormatException {
      throw const ParseException('The AI answer was not valid JSON.');
    }
    final list = decoded is List
        ? decoded
        : (decoded is Map && decoded['questions'] is List ? decoded['questions'] as List : null);
    if (list == null) throw const ParseException('The AI answer had no questions.');

    final questions = [
      for (final item in list)
        if (item is Map<String, dynamic>)
          QuizQuestion.fromJson(item)
        else
          throw const ParseException('A question had the wrong format.'),
    ];
    if (questions.length < expected) {
      throw const ParseException('The AI returned too few questions.');
    }
    final taken = questions.take(expected).toList();
    // Stable sort: guarantees difficulty never goes down through the quiz.
    final indexed = taken.asMap().entries.toList()
      ..sort((a, b) {
        final c = a.value.difficultyLevel.compareTo(b.value.difficultyLevel);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return [for (final e in indexed) e.value];
  }

  /// Extracts the generated text from a Gemini `generateContent` response.
  static String geminiText(dynamic body) {
    try {
      final parts = body['candidates'][0]['content']['parts'] as List;
      return parts.map((p) => p['text'] ?? '').join();
    } catch (_) {
      final feedback = body is Map ? body['promptFeedback'] : null;
      final reason = feedback is Map ? feedback['blockReason'] : null;
      throw ParseException(reason != null
          ? 'The AI refused this topic ($reason).'
          : 'The AI returned an empty answer.');
    }
  }

  /// Open Trivia DB (requested with `encode=url3986`): decode each field.
  static List<QuizQuestion> fromOpenTrivia(dynamic body, int level) {
    final results = body is Map ? body['results'] : null;
    if (results is! List) throw const ParseException();
    String d(dynamic s) => Uri.decodeComponent((s ?? '').toString());
    return [
      for (final r in results)
        () {
          final options = [
            ...(r['incorrect_answers'] as List).map(d),
            d(r['correct_answer']),
          ];
          return QuizQuestion.fromJson({
            'question': d(r['question']),
            'options': options,
            'correctIndex': options.length - 1,
            'difficulty': level,
          });
        }(),
    ];
  }
}
