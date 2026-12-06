/// App-level exception types. The error-mapping interceptor converts Dio
/// errors and API error responses into these, each with a message that is
/// safe to show to the user.
abstract class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection.']);
}

class ApiTimeoutException extends AppException {
  const ApiTimeoutException(
      [super.message = 'The server took too long to respond. Please try again.']);
}

class RateLimitException extends AppException {
  const RateLimitException(
      [super.message = 'Too many requests. Please wait a moment and retry.']);
}

class ServerException extends AppException {
  final int? statusCode;
  const ServerException([super.message = 'The server had a problem. Please try again later.', this.statusCode]);
}

/// API key missing / rejected.
class ApiAuthException extends AppException {
  const ApiAuthException([super.message = 'The API key is missing or was rejected.']);
}

class BadRequestException extends AppException {
  const BadRequestException([super.message = 'The request was not accepted by the server.']);
}

/// Open Trivia DB `response_code` errors.
class TriviaApiException extends AppException {
  final int code;
  const TriviaApiException(this.code, super.message);

  /// Maps Open Trivia DB response codes to readable messages.
  factory TriviaApiException.fromCode(int code) {
    switch (code) {
      case 1:
        return TriviaApiException(
            code, 'Not enough questions for this category and difficulty.');
      case 2:
        return TriviaApiException(code, 'Invalid quiz settings.');
      case 3:
        return TriviaApiException(code, 'The question session expired.');
      case 4:
        return TriviaApiException(
            code, 'All questions of this category were already used.');
      case 5:
        return TriviaApiException(
            code, 'Too many requests to the trivia server. Please wait.');
      default:
        return TriviaApiException(code, 'Unknown trivia server error ($code).');
    }
  }
}

/// The response arrived but is not in the expected shape / failed validation.
class ParseException extends AppException {
  const ParseException([super.message = 'Received invalid question data.']);
}

class AuthFailure extends AppException {
  const AuthFailure(super.message);
}
