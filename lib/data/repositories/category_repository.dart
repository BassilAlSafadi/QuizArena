import 'dart:convert';

import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/database/api_cache_dao.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/models/trivia_category.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';

/// Categories: API first, SQLite cache when offline, built-in list as last resort.
class CategoryRepository {
  static const _cacheKey = 'categories';
  static const builtIn = [
    TriviaCategory(name: 'General Knowledge'),
    TriviaCategory(name: 'Science & Nature'),
    TriviaCategory(name: 'Sports'),
    TriviaCategory(name: 'History'),
  ];

  final TriviaApi _api;
  final ApiCacheDao _cache;
  final CategoriesDao? _table;
  List<TriviaCategory>? _memo;

  CategoryRepository(this._api, this._cache, [this._table]);

  Future<List<TriviaCategory>> load() async {
    try {
      final categories = await _api.fetchCategories();
      await _cache.put(_cacheKey, jsonEncode(categories.map((c) => c.toJson()).toList()));
      await _table?.saveAll(categories); // `categories` table: cached questions point to it
      return _memo = categories;
    } on AppException {
      final cached = await _cache.get(_cacheKey);
      if (cached != null) {
        return _memo = [
          for (final c in jsonDecode(cached) as List)
            TriviaCategory.fromJson(c as Map<String, dynamic>),
        ];
      }
      return _memo = builtIn;
    }
  }

  /// Open Trivia DB id of a category name (null for built-in names).
  Future<int?> idFor(String name) async {
    final list = _memo ?? await load();
    for (final c in list) {
      if (c.name == name) return c.id;
    }
    return null;
  }
}
