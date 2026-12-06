import 'dart:convert';
import 'dart:math';

import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/database/api_cache_dao.dart';
import 'package:quiz_arena/data/models/difficulty_plan.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/models/quiz_set.dart';
import 'package:quiz_arena/data/remote/gemini_api.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';

/// Loads quiz questions.
///   1. Gemini generates them (4 options, rising difficulty);
///   2. if that fails (no key, quota, bad output) Open Trivia DB is used;
///   3. if there is no connection the last cached set is played offline.
class QuestionRepository {
  final GeminiApi _gemini;
  final TriviaApi _trivia;
  final CategoryRepository _categories;
  final ApiCacheDao _cache;
  final Random _random;

  QuestionRepository(this._gemini, this._trivia, this._categories, this._cache,
      {Random? random})
      : _random = random ?? Random();

  static String _key(String category, String difficulty, int count) =>
      'questions|$category|$difficulty|$count';

  Future<QuizSet> getQuestions({
    required String category,
    required String difficulty,
    required int count,
  }) async {
    final levels = DifficultyPlan.levels(difficulty: difficulty, count: count);
    final key = _key(category, difficulty, count);
    AppException? lastError;

    // 1. Gemini (one extra attempt if the AI produced invalid output).
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final generated = await _gemini.generateQuestions(category: category, levels: levels);
        final questions = generated.map(_shuffleOptions).toList();
        await _cache.put(key, jsonEncode(questions.map((q) => q.toJson()).toList()));
        return QuizSet(questions, QuestionSource.gemini);
      } on ParseException catch (e) {
        lastError = e;
      } on AppException catch (e) {
        lastError = e;
        break;
      }
    }

    // 2. Open Trivia DB (pointless when offline).
    if (lastError is! NetworkException) {
      try {
        final questions = await _fromOpenTrivia(category, levels);
        await _cache.put(key, jsonEncode(questions.map((q) => q.toJson()).toList()));
        return QuizSet(questions, QuestionSource.openTrivia);
      } on AppException catch (e) {
        lastError ??= e;
        if (lastError is ApiAuthException) lastError = e;
      }
    }

    // 3. Cached questions.
    final cached = await _cache.get(key) ?? await _cache.latestWithPrefix('questions|$category|');
    if (cached != null) {
      final list = [
        for (final q in jsonDecode(cached) as List)
          QuizQuestion.fromJson(q as Map<String, dynamic>),
      ].take(count).toList();
      if (list.isNotEmpty) return QuizSet(list, QuestionSource.cache);
    }
    throw lastError ?? const NetworkException();
  }

  /// One request per difficulty bucket, easiest first, so difficulty still rises.
  Future<List<QuizQuestion>> _fromOpenTrivia(String category, List<int> levels) async {
    final categoryId = await _categories.idFor(category);
    final result = <QuizQuestion>[];
    var i = 0;
    while (i < levels.length) {
      final bucket = DifficultyPlan.triviaBucket(levels[i]);
      var j = i;
      while (j < levels.length && DifficultyPlan.triviaBucket(levels[j]) == bucket) {
        j++;
      }
      final part = await _trivia.fetchQuestions(
        amount: j - i,
        bucket: bucket,
        level: levels[i],
        categoryId: categoryId,
      );
      result.addAll(part.map(_shuffleOptions));
      i = j;
    }
    return result;
  }

  /// LLMs favour some answer positions, so options are shuffled locally.
  QuizQuestion _shuffleOptions(QuizQuestion q) =>
      q.withOptionOrder([0, 1, 2, 3]..shuffle(_random));
}
