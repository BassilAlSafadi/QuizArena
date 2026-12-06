import 'dart:async';

/// Serialises calls so that consecutive ones are at least [minInterval] apart
/// (used for the Open Trivia DB rate limit of 1 request / 5 s).
class RequestSpacer {
  final Duration minInterval;
  DateTime? _last;
  Future<void> _tail = Future.value();

  RequestSpacer(this.minInterval);

  Future<void> acquire() {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    return previous.then((_) async {
      final last = _last;
      if (last != null) {
        final wait = minInterval - DateTime.now().difference(last);
        if (wait > Duration.zero) await Future.delayed(wait);
      }
      _last = DateTime.now();
      done.complete();
    });
  }
}
