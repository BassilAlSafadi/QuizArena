import 'package:firebase_auth/firebase_auth.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Sign-in with Firebase Authentication. While Firebase is not configured
/// (see `firebase_options.dart`) it falls back to the local account store so
/// the app stays usable in development.
///
/// Methods return an error message, or null on success.
class AuthRepository {
  final SyncTrigger _sync;
  AuthRepository(this._sync);

  bool get usesFirebase => FirebaseBootstrap.ready;

  /// Firebase uid of the signed-in player (null when using the local fallback).
  String? get currentUid => usesFirebase ? FirebaseAuth.instance.currentUser?.uid : null;

  Future<String?> register(String name, String email, String password) async {
    if (!usesFirebase) return AppStorage.register(name, email, password);
    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user?.updateDisplayName(name.trim());
      await _sync.queueProfile(uid: cred.user!.uid, name: name.trim(), email: email.trim());
      await FirebaseAuth.instance.signOut(); // user logs in on the next screen
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  Future<String?> login(String email, String password) async {
    if (!usesFirebase) return AppStorage.login(email, password);
    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = cred.user!;
      final name = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : email.split('@').first;
      await AppStorage.openSession(email, name);
      await _sync.queueProfile(uid: user.uid, name: name, email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!usesFirebase) return 'Password recovery needs Firebase to be configured.';
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  Future<void> logout() async {
    if (usesFirebase) await FirebaseAuth.instance.signOut();
    await AppStorage.logout();
  }

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Wrong email or password';
      case 'email-already-in-use':
        return 'An account with this email already exists';
      case 'invalid-email':
        return 'Please enter a valid email';
      case 'weak-password':
        return 'Password is too weak';
      case 'network-request-failed':
        return 'No internet connection';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        return e.message ?? 'Authentication failed';
    }
  }
}
