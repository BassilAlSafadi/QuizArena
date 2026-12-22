import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';

/// Sent and received friend challenges.
class ChallengesViewModel extends ChangeNotifier {
  final ChallengeRepository _repository;
  ChallengesViewModel(this._repository);

  List<Challenge> received = const [];
  List<Challenge> sent = const [];
  bool isLoading = false;
  String? error;
  bool _disposed = false;

  bool get isAvailable => _repository.isAvailable;

  Future<void> load() async {
    if (!isAvailable) return;
    isLoading = true;
    error = null;
    _notify();
    try {
      received = await _repository.challenges(sent: false);
      sent = await _repository.challenges(sent: true);
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load challenges. Check your connection.';
    } finally {
      isLoading = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
