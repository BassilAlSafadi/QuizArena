import 'package:dio/dio.dart';
import 'package:quiz_arena/core/network/request_spacer.dart';

/// Spaces out requests to a rate-limited host so the API's limit is respected.
class RateLimitInterceptor extends Interceptor {
  final String host;
  final RequestSpacer spacer;
  RateLimitInterceptor({required this.host, required this.spacer});

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.uri.host == host) await spacer.acquire();
    handler.next(options);
  }
}
