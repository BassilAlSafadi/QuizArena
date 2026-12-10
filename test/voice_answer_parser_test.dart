import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/utils/voice_answer_parser.dart';

void main() {
  const options = ['Paris', 'London', 'Berlin', 'Madrid'];

  test('letters', () {
    expect(parseVoiceAnswer('A', options), 0);
    expect(parseVoiceAnswer('option B', options), 1);
    expect(parseVoiceAnswer('answer see', options), 2);
    expect(parseVoiceAnswer('the answer is D', options), 3);
  });

  test('answer text', () {
    expect(parseVoiceAnswer('Berlin', options), 2);
    expect(parseVoiceAnswer('I think it is Madrid', options), 3);
  });

  test('no match', () {
    expect(parseVoiceAnswer('banana', options), isNull);
    expect(parseVoiceAnswer('', options), isNull);
  });
}