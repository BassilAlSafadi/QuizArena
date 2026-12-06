import 'package:dio/dio.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/network/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/core/network/interceptors/header_token_interceptor.dart';
import 'package:quiz_arena/core/network/interceptors/logging_interceptor.dart';
import 'package:quiz_arena/core/network/interceptors/rate_limit_interceptor.dart';
import 'package:quiz_arena/core/network/interceptors/retry_interceptor.dart';
import 'package:quiz_arena/core/network/request_spacer.dart';

/// Builds the single configured Dio client used by every API data source.
///
/// Interceptor order matters (request side runs top to bottom):
///  1. header/token   - API key header, Open Trivia session token
///  2. rate limit     - spaces out Open Trivia requests
///  3. logging        - dev builds only
///  4. retry          - backoff for timeouts / 429 / 5xx
///  5. error mapping  - Dio + API errors -> [AppException]
class DioClient {
  DioClient._();

  static Dio create(AppConfig config, {HttpClientAdapter? adapter, Future<void> Function(Duration)? retryDelay}) {
    final options = BaseOptions(
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.connectTimeout,
      headers: {'Accept': 'application/json'},
      responseType: ResponseType.json,
    );
    final dio = Dio(options);
    final tokenDio = Dio(options);
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      tokenDio.httpClientAdapter = adapter;
    }

    final spacer = RequestSpacer(config.triviaMinInterval);
    final triviaHost = Uri.parse(config.triviaBaseUrl).host;

    final headerToken = HeaderTokenInterceptor(
        config: config, tokenDio: tokenDio, spacer: spacer)
      ..dio = dio;

    dio.interceptors.addAll([
      headerToken,
      RateLimitInterceptor(host: triviaHost, spacer: spacer),
      if (config.isDev) AppLoggingInterceptor(),
      RetryInterceptor(
          dio: dio,
          maxRetries: config.maxRetries,
          baseDelay: config.retryBaseDelay,
          delay: retryDelay),
      ErrorMappingInterceptor(triviaHost: triviaHost),
    ]);
    return dio;
  }
}

/// Runs an API call and rethrows mapped errors as [AppException].
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    final err = e.error;
    if (err is AppException) throw err;
    throw ErrorMappingInterceptor.map(e);
  }
}
