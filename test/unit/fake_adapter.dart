import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Test double for the network: returns scripted responses and records requests.
class FakeAdapter implements HttpClientAdapter {
  final List<ResponseBody Function(RequestOptions)> _queue = [];
  final List<RequestOptions> requests = [];

  FakeAdapter reply(Object json, {int status = 200, Map<String, List<String>>? headers}) {
    _queue.add((_) => ResponseBody.fromString(jsonEncode(json), status,
        headers: {Headers.contentTypeHeader: ['application/json'], ...?headers}));
    return this;
  }

  FakeAdapter fail(DioExceptionType type) {
    _queue.add((o) => throw DioException(requestOptions: o, type: type));
    return this;
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (_queue.isEmpty) throw StateError('No scripted response for ${options.uri}');
    return _queue.removeAt(0)(options);
  }

  @override
  void close({bool force = false}) {}
}
