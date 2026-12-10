import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/utils/validators.dart';

void main() {
  test('nickname length', () {
    expect(nicknameError('ab'), isNotNull);
    expect(nicknameError('abc'), isNull);
    expect(nicknameError('a' * 15), isNull);
    expect(nicknameError('a' * 16), isNotNull);
  });

  test('question count 5-50', () {
    expect(questionCountError(4), isNotNull);
    expect(questionCountError(5), isNull);
    expect(questionCountError(50), isNull);
    expect(questionCountError(51), isNotNull);
  });

  test('pass and play names', () {
    expect(passAndPlayNamesError(['Ali', 'Sara']), isNull);
    expect(passAndPlayNamesError(['Ali', 'ali']), isNotNull);
    expect(passAndPlayNamesError(['Ali', '']), isNotNull);
    expect(passAndPlayNamesError(['Ali']), isNotNull);
  });

  test('custom question', () {
    expect(
        customQuestionError(
            question: 'Q?', options: ['a', 'b', 'c', 'd'], correctIndex: 1),
        isNull);
    expect(
        customQuestionError(
            question: 'Q?', options: ['a', 'a', 'c', 'd'], correctIndex: 1),
        isNotNull);
    expect(
        customQuestionError(
            question: '', options: ['a', 'b', 'c', 'd'], correctIndex: 1),
        isNotNull);
    expect(
        customQuestionError(
            question: 'Q?', options: ['a', 'b', 'c', 'd'], correctIndex: null),
        isNotNull);
  });
}