import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Logs requests/responses. Only added to the client in dev builds, and the
/// API key header is never printed.
class AppLoggingInterceptor extends Interceptor {
  void Function(String) log;
  AppLoggingInterceptor({void Function(String)? log})
      : log = log ?? ((m) => debugPrint(m));

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    log('--> ${options.method} ${options.uri.replace(queryParameters: _mask(options.uri.queryParameters))}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    log('<-- ${response.statusCode} ${response.requestOptions.uri.path}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    log('<-- ERROR ${err.type.name} ${err.response?.statusCode ?? ''} ${err.requestOptions.uri.path}');
    handler.next(err);
  }

  Map<String, dynamic> _mask(Map<String, dynamic> q) =>
      q.map((k, v) => MapEntry(k, k == 'token' || k == 'key' ? '***' : v));
}
