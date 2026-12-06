/// Build flavour, selected with `--dart-define=ENV=dev|prod`.
enum AppFlavor { dev, prod }

/// Environment configuration. Nothing network-related is hard-coded in
/// screens or view-models: base URLs, timeouts, retry policy and secrets all
/// come from here.
///
/// Run with e.g.
/// `flutter run --dart-define-from-file=env/dev.json`
/// (see `env/dev.example.json`).
class AppConfig {
  final AppFlavor flavor;
  final String geminiBaseUrl;
  final String geminiModel;
  final String geminiApiKey;
  final String triviaBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final int maxRetries;
  final Duration retryBaseDelay;

  /// Open Trivia DB allows one request per IP every 5 seconds.
  final Duration triviaMinInterval;

  const AppConfig({
    required this.flavor,
    required this.geminiBaseUrl,
    required this.geminiModel,
    required this.geminiApiKey,
    required this.triviaBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.maxRetries,
    required this.retryBaseDelay,
    required this.triviaMinInterval,
  });

  bool get isDev => flavor == AppFlavor.dev;
  bool get hasGeminiKey => geminiApiKey.trim().isNotEmpty;

  static const _env = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const _geminiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _geminiModel = String.fromEnvironment('GEMINI_MODEL');
  static const _geminiUrl = String.fromEnvironment('GEMINI_BASE_URL');
  static const _triviaUrl = String.fromEnvironment('TRIVIA_BASE_URL');

  /// Builds the config for the flavour chosen with `--dart-define`.
  factory AppConfig.fromEnvironment() {
    final prod = _env == 'prod';
    return AppConfig(
      flavor: prod ? AppFlavor.prod : AppFlavor.dev,
      geminiBaseUrl: _geminiUrl.isNotEmpty
          ? _geminiUrl
          : 'https://generativelanguage.googleapis.com/v1beta',
      geminiModel: _geminiModel.isNotEmpty ? _geminiModel : 'gemini-2.5-flash',
      geminiApiKey: _geminiKey,
      triviaBaseUrl: _triviaUrl.isNotEmpty ? _triviaUrl : 'https://opentdb.com',
      connectTimeout: Duration(seconds: prod ? 15 : 30),
      receiveTimeout: Duration(seconds: prod ? 60 : 90),
      maxRetries: prod ? 2 : 3,
      retryBaseDelay: const Duration(milliseconds: 600),
      triviaMinInterval: const Duration(seconds: 5),
    );
  }
}
