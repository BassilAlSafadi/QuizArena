import 'package:dio/dio.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/network/dio_client.dart';
import 'package:quiz_arena/core/network/interceptors/header_token_interceptor.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/remote/question_parser.dart';

/// Open Trivia DB: category list (and fallback questions with a session token).
class TriviaApi {
  final Dio _dio;
  final AppConfig _config;
  TriviaApi(this._dio, this._config);

  Future<List<TriviaCategory>> fetchCategories() => guardApi(() async {
        final r = await _dio.get('${_config.triviaBaseUrl}/api_category.php');
        final list = r.data is Map ? r.data['trivia_categories'] : null;
        if (list is! List) {
          throw const ParseException('Could not read the category list.');
        }
        return [
          for (final c in list)
            TriviaCategory(id: c['id'] as int, name: c['name'] as String),
        ];
      });

  /// Multiple-choice questions (4 options), encoded as url3986 and decoded
  /// in [QuestionParser]. The token interceptor adds the session token.
  Future<List<QuizQuestion>> fetchQuestions({
    required int amount,
    required String bucket, // easy | medium | hard
    required int level,
    int? categoryId,
  }) =>
      guardApi(() async {
        final r = await _dio.get(
          '${_config.triviaBaseUrl}/api.php',
          queryParameters: {
            'amount': amount,
            'type': 'multiple',
            'difficulty': bucket,
            'encode': 'url3986',
            if (categoryId != null) 'category': categoryId,
          },
          options: Options(extra: {kUseTriviaToken: true}),
        );
        return QuestionParser.fromOpenTrivia(r.data, level);
      });
}
