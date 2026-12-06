import 'package:dio/dio.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';

/// Converts Dio errors and the APIs' own error responses into [AppException]s.
/// Callers read the mapped error with `ApiGuard` (`DioException.error`).
class ErrorMappingInterceptor extends Interceptor {
  /// Host of Open Trivia DB: its errors come as HTTP 200 + `response_code`.
  final String triviaHost;
  ErrorMappingInterceptor({required this.triviaHost});

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final data = response.data;
    if (response.requestOptions.uri.host == triviaHost &&
        data is Map &&
        data['response_code'] is int &&
        data['response_code'] != 0) {
      return handler.reject(DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: TriviaApiException.fromCode(data['response_code'] as int),
      ));
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is AppException) return handler.next(err);
    handler.next(DioException(
      requestOptions: err.requestOptions,
      response: err.response,
      type: err.type,
      error: map(err),
    ));
  }

  static AppException map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        if (code == 401 || code == 403) return const ApiAuthException();
        if (code == 429) return const RateLimitException();
        if (code == 400) return BadRequestException(_apiMessage(e.response) ?? 'The request was not accepted by the server.');
        if (code >= 500) return ServerException('The server had a problem. Please try again later.', code);
        return ServerException('Unexpected server response ($code).', code);
      case DioExceptionType.cancel:
        return const NetworkException('Request cancelled.');
      default:
        return const NetworkException('Could not reach the server.');
    }
  }

  /// Gemini errors look like `{ "error": { "message": ... } }`.
  static String? _apiMessage(Response? r) {
    final d = r?.data;
    if (d is Map && d['error'] is Map) return d['error']['message']?.toString();
    return null;
  }
}
