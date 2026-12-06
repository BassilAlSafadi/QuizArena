import 'package:dio/dio.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/network/request_spacer.dart';

/// Request extra flag: this Open Trivia DB question request needs a session token.
const String kUseTriviaToken = 'useTriviaToken';

/// Header + token interceptor.
///
/// * Gemini requests get the `x-goog-api-key` header (from the environment
///   config, never hard-coded).
/// * Open Trivia DB question requests get a session token so questions do not
///   repeat. The token is requested lazily; when the API answers with
///   `response_code` 3 (token not found) or 4 (token exhausted) a new token is
///   obtained (new / reset) and the request is repeated once automatically.
class HeaderTokenInterceptor extends Interceptor {
  final AppConfig config;
  final Dio _tokenDio; // plain client without interceptors (avoids recursion)
  final RequestSpacer _spacer;
  late Dio dio; // the fully configured client, set by DioClient

  String? _token;
  String? get token => _token;

  HeaderTokenInterceptor({
    required this.config,
    required Dio tokenDio,
    required RequestSpacer spacer,
  })  : _tokenDio = tokenDio,
        _spacer = spacer;

  bool _isTrivia(Uri u) => u.host == Uri.parse(config.triviaBaseUrl).host;
  bool _isGemini(Uri u) => u.host == Uri.parse(config.geminiBaseUrl).host;

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      if (_isGemini(options.uri)) {
        if (!config.hasGeminiKey) {
          return handler.reject(DioException(
            requestOptions: options,
            error: const ApiAuthException(
                'Gemini API key is missing. Run with --dart-define-from-file=env/dev.json'),
          ));
        }
        options.headers['x-goog-api-key'] = config.geminiApiKey;
      } else if (_isTrivia(options.uri) && options.extra[kUseTriviaToken] == true) {
        _token ??= await _requestToken();
        options.queryParameters['token'] = _token;
      }
      handler.next(options);
    } on DioException catch (e) {
      handler.reject(DioException(
          requestOptions: options, error: e.error ?? e, type: e.type));
    }
  }

  @override
  Future<void> onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    final options = response.requestOptions;
    final data = response.data;
    if (options.extra[kUseTriviaToken] == true &&
        options.extra['tokenRetried'] != true &&
        data is Map &&
        (data['response_code'] == 3 || data['response_code'] == 4)) {
      try {
        if (data['response_code'] == 4 && _token != null) {
          await _resetToken(_token!); // exhausted: same token, history cleared
        } else {
          _token = await _requestToken(); // missing/expired: new token
        }
        options.extra['tokenRetried'] = true;
        options.queryParameters['token'] = _token;
        return handler.resolve(await dio.fetch(options));
      } on DioException catch (e) {
        return handler.reject(e);
      }
    }
    handler.next(response);
  }

  Future<String> _requestToken() async {
    await _spacer.acquire();
    final r = await _tokenDio.get('${config.triviaBaseUrl}/api_token.php',
        queryParameters: {'command': 'request'});
    final t = r.data is Map ? r.data['token'] : null;
    if (t is! String || t.isEmpty) {
      throw DioException(
          requestOptions: r.requestOptions,
          error: const ParseException('Could not get a trivia session token.'));
    }
    return t;
  }

  Future<void> _resetToken(String token) async {
    await _spacer.acquire();
    await _tokenDio.get('${config.triviaBaseUrl}/api_token.php',
        queryParameters: {'command': 'reset', 'token': token});
  }
}
