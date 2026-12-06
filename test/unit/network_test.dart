import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/core/network/dio_client.dart';
import 'package:quiz_arena/core/network/interceptors/header_token_interceptor.dart';
import 'package:quiz_arena/data/remote/gemini_api.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';

import 'fake_adapter.dart';

AppConfig config({String key = 'test-key'}) => AppConfig(
      flavor: AppFlavor.prod, // no logging output in tests
      geminiBaseUrl: 'https://gemini.test/v1beta',
      geminiModel: 'm',
      geminiApiKey: key,
      triviaBaseUrl: 'https://trivia.test',
      connectTimeout: const Duration(seconds: 1),
      receiveTimeout: const Duration(seconds: 1),
      maxRetries: 2,
      retryBaseDelay: Duration.zero,
      triviaMinInterval: Duration.zero,
    );

Dio client(FakeAdapter a, {AppConfig? c}) =>
    DioClient.create(c ?? config(), adapter: a, retryDelay: (_) async {});

Map<String, dynamic> geminiBody(String text) => {
      'candidates': [
        {'content': {'parts': [{'text': text}]}}
      ]
    };

const questionsJson =
    '[{"question":"Q1","options":["a","b","c","d"],"correctIndex":1,"difficulty":1},'
    '{"question":"Q2","options":["a","b","c","d"],"correctIndex":3,"difficulty":2}]';

void main() {
  group('header interceptor', () {
    test('adds the Gemini API key header', () async {
      final adapter = FakeAdapter()..reply(geminiBody(questionsJson));
      final api = GeminiApi(client(adapter), config());
      final qs = await api.generateQuestions(category: 'Science', levels: [1, 2]);
      expect(qs, hasLength(2));
      expect(adapter.requests.single.headers['x-goog-api-key'], 'test-key');
      final prompt = adapter.requests.single.data['contents'][0]['parts'][0]['text'] as String;
      expect(prompt, contains('EXACTLY 4 answer options'));
    });

    test('missing key -> ApiAuthException without calling the network', () async {
      final adapter = FakeAdapter();
      final api = GeminiApi(client(adapter, c: config(key: '')), config(key: ''));
      expect(api.generateQuestions(category: 'x', levels: [1]), throwsA(isA<ApiAuthException>()));
      expect(adapter.requests, isEmpty);
    });
  });

  group('token interceptor', () {
    const okQuestions = {
      'response_code': 0,
      'results': [
        {
          'question': 'What%20is%201%2B1%3F',
          'correct_answer': '2',
          'incorrect_answers': ['3', '4', '5'],
        }
      ]
    };

    test('requests a session token and adds it to question requests', () async {
      final adapter = FakeAdapter()
        ..reply({'response_code': 0, 'token': 'T1'})
        ..reply(okQuestions);
      final api = TriviaApi(client(adapter), config());
      final qs = await api.fetchQuestions(amount: 1, bucket: 'easy', level: 1);
      expect(qs.single.question, 'What is 1+1?'); // url3986 decoded in model layer
      expect(qs.single.options, hasLength(4));
      expect(adapter.requests.last.queryParameters['token'], 'T1');
    });

    test('recovers when the token is missing (response_code 3)', () async {
      final adapter = FakeAdapter()
        ..reply({'response_code': 0, 'token': 'OLD'})
        ..reply({'response_code': 3, 'results': []})
        ..reply({'response_code': 0, 'token': 'NEW'})
        ..reply(okQuestions);
      final api = TriviaApi(client(adapter), config());
      final qs = await api.fetchQuestions(amount: 1, bucket: 'easy', level: 1);
      expect(qs, hasLength(1));
      expect(adapter.requests.last.queryParameters['token'], 'NEW');
    });

    test('resets the token when it is used up (response_code 4)', () async {
      final adapter = FakeAdapter()
        ..reply({'response_code': 0, 'token': 'T'})
        ..reply({'response_code': 4, 'results': []})
        ..reply({'response_code': 0, 'token': 'T'}) // reset answer
        ..reply(okQuestions);
      final api = TriviaApi(client(adapter), config());
      await api.fetchQuestions(amount: 1, bucket: 'easy', level: 1);
      expect(adapter.requests[2].queryParameters['command'], 'reset');
    });

    test('other response codes become TriviaApiException', () async {
      final adapter = FakeAdapter()
        ..reply({'response_code': 0, 'token': 'T'})
        ..reply({'response_code': 1, 'results': []});
      final api = TriviaApi(client(adapter), config());
      expect(api.fetchQuestions(amount: 50, bucket: 'hard', level: 5),
          throwsA(isA<TriviaApiException>().having((e) => e.code, 'code', 1)));
    });

    test('kUseTriviaToken constant is stable', () => expect(kUseTriviaToken, 'useTriviaToken'));
  });

  group('retry + error mapping', () {
    test('retries 500 then succeeds', () async {
      final adapter = FakeAdapter()
        ..reply({'error': {}}, status: 500)
        ..reply(geminiBody(questionsJson));
      final api = GeminiApi(client(adapter), config());
      expect(await api.generateQuestions(category: 'x', levels: [1, 2]), hasLength(2));
      expect(adapter.requests, hasLength(2));
    });

    test('retries timeouts then maps to ApiTimeoutException', () async {
      final adapter = FakeAdapter()
        ..fail(DioExceptionType.receiveTimeout)
        ..fail(DioExceptionType.receiveTimeout)
        ..fail(DioExceptionType.receiveTimeout);
      final api = GeminiApi(client(adapter), config());
      await expectLater(api.generateQuestions(category: 'x', levels: [1]),
          throwsA(isA<ApiTimeoutException>()));
      expect(adapter.requests, hasLength(3)); // 1 + maxRetries(2)
    });

    test('429 -> RateLimitException, 403 -> ApiAuthException (no retry on 403)', () async {
      final a1 = FakeAdapter()..reply({}, status: 429)..reply({}, status: 429)..reply({}, status: 429);
      await expectLater(GeminiApi(client(a1), config()).generateQuestions(category: 'x', levels: [1]),
          throwsA(isA<RateLimitException>()));
      final a2 = FakeAdapter()..reply({}, status: 403);
      await expectLater(GeminiApi(client(a2), config()).generateQuestions(category: 'x', levels: [1]),
          throwsA(isA<ApiAuthException>()));
      expect(a2.requests, hasLength(1));
    });

    test('connection error -> NetworkException', () async {
      final adapter = FakeAdapter()..fail(DioExceptionType.connectionError);
      await expectLater(GeminiApi(client(adapter), config()).generateQuestions(category: 'x', levels: [1]),
          throwsA(isA<NetworkException>()));
    });
  });
}
