import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/viewmodels/match_history_view_model.dart';

/// Profile: identity and nickname on top of the history statistics.
class ProfileViewModel extends MatchHistoryViewModel {
  final AuthRepository _auth;
  ProfileViewModel(super.repository, this._auth);

  String get name => _auth.playerName;
  String? get email => _auth.email;
  bool get isGuest => _auth.isGuest;

  /// Returns why the nickname was refused, or null once saved.
  Future<String?> changeNickname(String nickname) async {
    final error = await _auth.changeNickname(nickname);
    if (error == null) await load();
    return error;
  }

  Future<void> logout() => _auth.logout();
}
