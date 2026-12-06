import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';

/// Friend challenges and shared question packs (Firestore). UI for these
/// screens is built on top of this repository.
class ChallengeRepository {
  final FirestoreDataSource? Function() _remote;
  final AuthRepository _auth;
  ChallengeRepository(this._remote, this._auth);

  FirestoreDataSource get _ds {
    final r = FirebaseBootstrap.ready ? _remote() : null;
    if (r == null || _auth.currentUid == null) {
      throw const AuthFailure('Sign in with an online account to use challenges.');
    }
    return r;
  }

  Future<String> createChallenge({
    required String creatorName,
    required String category,
    required String difficulty,
    required List<QuizQuestion> questions,
  }) =>
      _ds.createChallenge(
        creatorUid: _auth.currentUid!,
        creatorName: creatorName,
        category: category,
        difficulty: difficulty,
        questions: questions,
      );

  /// The exact question set stored with the challenge.
  Future<List<QuizQuestion>> loadChallengeQuestions(String id) async {
    final data = await _ds.fetchChallenge(id);
    if (data == null) throw const BadRequestException('Challenge not found.');
    return [
      for (final q in data['questions'] as List)
        QuizQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ];
  }

  /// False when the player already completed this challenge (first attempt counts).
  Future<bool> submitAttempt({required String challengeId, required String name, required int score}) =>
      _ds.submitChallengeAttempt(
          challengeId: challengeId, uid: _auth.currentUid!, name: name, score: score);

  Future<String> publishPack(String title, List<QuizQuestion> questions) =>
      _ds.publishPack(ownerUid: _auth.currentUid!, title: title, questions: questions);

  Future<List<Map<String, dynamic>>> sharedPacks() => _ds.fetchPacks();
}
