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
  }) async {
    await stop();
    if (!enabled.value) return;
    final session = _session;

    const labels = ['A', 'B', 'C', 'D'];
    final text = StringBuffer(question);
    for (var i = 0; i < options.length; i++) {
      if (!isHidden(i)) text.write(' ${labels[i]}. ${options[i]}.');
    }
    await _tts.speak(text.toString());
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

  Future<void> stop() async {
    _session++;
    await _tts.stop();
    if (_sttReady) await _stt.cancel();
  }
}