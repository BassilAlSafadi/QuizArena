import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:quiz_arena/core/utils/voice_answer_parser.dart';

/// Reads a question aloud, then listens for a spoken answer.
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  final ValueNotifier<bool> enabled = ValueNotifier(true);
  bool _sttReady = false;
  int _session = 0; // changes whenever a new question starts or voice stops

  Future<void> init() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> readAndListen({
    required String question,
    required List<String> options,
    required bool Function(int index) isHidden,
    required void Function(int index) onAnswer,
    VoidCallback? onSpoken,
  }) async {
    await stop();
    if (!enabled.value) {
      onSpoken?.call();
      return;
    }
    final session = _session;

    const labels = ['A', 'B', 'C', 'D'];
    final text = StringBuffer(question);
    for (var i = 0; i < options.length; i++) {
      if (!isHidden(i)) text.write(' ${labels[i]}. ${options[i]}.');
    }
    try {
      await _tts.speak(text.toString());
    } finally {
      onSpoken?.call(); // the countdown starts after the question is read
    }
    if (session != _session || !enabled.value) return;

    if (!_sttReady) {
      _sttReady = await _stt.initialize(onError: (_) {});
    }
    if (!_sttReady || session != _session) return; // mic denied: skip silently

    await _stt.listen(
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (r) {
        if (session != _session || !r.finalResult) return;
        final i = parseVoiceAnswer(r.recognizedWords, options);
        if (i != null && !isHidden(i)) {
          _session++;
          onAnswer(i);
        }
      },
    );
  }

  /// Listens for one spoken command. Returns null when nothing was heard or the
  /// microphone is not available.
  Future<String?> listenOnce() async {
    await stop();
    if (!_sttReady) _sttReady = await _stt.initialize(onError: (_) {});
    if (!_sttReady) return null;
    final heard = Completer<String?>();
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 5),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (r) {
        if (r.finalResult && !heard.isCompleted) {
          heard.complete(r.recognizedWords);
        }
      },
    );
    return heard.future.timeout(const Duration(seconds: 7), onTimeout: () => null);
  }

  Future<void> stop() async {
    _session++;
    await _tts.stop();
    if (_sttReady) await _stt.cancel();
  }
}