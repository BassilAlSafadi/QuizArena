import 'dart:math';

import 'package:dio/dio.dart';

/// Retries timeouts, HTTP 408/429 and 5xx responses with exponential backoff
/// (+ jitter). A `Retry-After` header is honoured. Also retries the Open
/// Trivia DB's own "rate limit" answer (`response_code` 5).
class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int maxRetries;
  final Duration baseDelay;
  final Future<void> Function(Duration) delay;
  final Random _random = Random();

  RetryInterceptor({
    required this.dio,
    required this.maxRetries,
    required this.baseDelay,
    Future<void> Function(Duration)? delay,
  }) : delay = delay ?? Future.delayed;

  static const _key = 'retryCount';

  bool _retryable(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.badResponse:
        final c = e.response?.statusCode ?? 0;
        return c == 408 || c == 429 || c >= 500;
      default:
        return false;
    }
  }

  Duration _backoff(int attempt, Response? response) {
    final retryAfter = int.tryParse(response?.headers.value('retry-after') ?? '');
    if (retryAfter != null) return Duration(seconds: min(retryAfter, 30));
    final ms = baseDelay.inMilliseconds * pow(2, attempt).toInt();
    return Duration(milliseconds: ms + _random.nextInt(250));
  }

  @override
  Future<void> onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    final data = response.data;
    final attempt = (response.requestOptions.extra[_key] as int?) ?? 0;
    if (data is Map && data['response_code'] == 5 && attempt < maxRetries) {
      response.requestOptions.extra[_key] = attempt + 1;
      await delay(_backoff(attempt, response));
      try {
        return handler.resolve(await dio.fetch(response.requestOptions));
      } on DioException catch (e) {
        return handler.reject(e);
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = (err.requestOptions.extra[_key] as int?) ?? 0;
    if (!_retryable(err) || attempt >= maxRetries) return handler.next(err);

    err.requestOptions.extra[_key] = attempt + 1;
    await delay(_backoff(attempt, err.response));
    try {
      handler.resolve(await dio.fetch(err.requestOptions));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
