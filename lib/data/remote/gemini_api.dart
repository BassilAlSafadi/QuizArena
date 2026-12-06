import 'package:dio/dio.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/network/dio_client.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/remote/question_parser.dart';
import 'package:quiz_arena/data/remote/quiz_prompt.dart';

/// Gemini REST API (generateContent) - generates the quiz questions.
class GeminiApi {
  final Dio _dio;
  final AppConfig _config;
  GeminiApi(this._dio, this._config);

  /// Questions for [category], one per entry of [levels] (rising difficulty).
  Future<List<QuizQuestion>> generateQuestions({
    required String category,
    required List<int> levels,
  }) {
    return guardApi(() async {
      final response = await _dio.post(
        '${_config.geminiBaseUrl}/models/${_config.geminiModel}:generateContent',
        data: {
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': QuizPrompt.build(category: category, levels: levels)}
              ],
            }
          ],
          'generationConfig': {
            'temperature': 0.9,
            'responseMimeType': 'application/json',
            'responseSchema': QuizPrompt.responseSchema(),
          },
        },
      );
      final text = QuestionParser.geminiText(response.data);
      return QuestionParser.fromGeminiText(text, levels.length);
    });
  }
}
