import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:quiz_arena/core/utils/validators.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';
import 'package:quiz_arena/data/remote/firestore_data_source.dart';
import 'package:quiz_arena/data/repositories/sync_trigger.dart';

/// Sign-in with Firebase Authentication. While Firebase is not configured
/// (see `firebase_options.dart`) it falls back to the local account store so
/// the app stays usable in development.
///
/// Methods return an error message, or null on success.
class AuthRepository {
  final SyncTrigger _sync;
  final FirestoreDataSource? Function()? _remote;
  AuthRepository(this._sync, {FirestoreDataSource? Function()? remote})
      : _remote = remote;

  bool get usesFirebase => FirebaseBootstrap.ready;

  /// Firebase uid of the signed-in player (null when using the local fallback).
  String? get currentUid => usesFirebase ? FirebaseAuth.instance.currentUser?.uid : null;

  bool get isGuest => AppStorage.isGuest;
  String get playerName => AppStorage.playerName;
  String? get email => AppStorage.currentEmail;

  /// Plays without an account; games stay on this device.
  Future<void> continueAsGuest() async {
    await _signOutFirebase();
    await AppStorage.openGuest();
  }

  /// Whether another player already uses [nickname]. An unreachable server
  /// cannot prove that, so it counts as free.
  Future<bool> _isTakenOnline(String nickname) async {
    final remote = _remote?.call();
    if (remote == null) return false;
    try {
      final owner = await remote.findPlayerByNickname(nickname);
      return owner != null && owner.uid != currentUid;
    } catch (_) {
      return false;
    }
  }

  /// Validates and stores a new nickname (3-15 characters, unique).
  Future<String?> changeNickname(String name) async {
    if (isGuest) return 'Create an account to choose a nickname';
    final error = await uniqueNicknameError(
      name,
      (wanted) async => usesFirebase
          ? _isTakenOnline(wanted)
          : AppStorage.isNicknameTaken(wanted, exceptEmail: email),
    );
    if (error != null) return error;
    await AppStorage.rename(name);
    final uid = currentUid;
    if (uid != null) {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(name.trim());
      await _sync.queueProfile(uid: uid, name: name.trim(), email: email ?? '');
    }
    return null;
  }

  /// A display name turned into a free nickname (used for Google accounts).
  Future<String> _nicknameFrom(String name) async {
    var base = name.trim();
    if (base.length < 3) base = 'Player $base'.trim();
    if (base.length > 15) base = base.substring(0, 15).trim();
    var candidate = base;
    for (var n = 2; n < 50 && await _isTakenOnline(candidate); n++) {
      final suffix = '$n';
      final cut = base.length + suffix.length > 15 ? 15 - suffix.length : base.length;
      candidate = '${base.substring(0, cut)}$suffix';
    }
    return candidate;
  }

  Future<String?> register(String name, String email, String password) async {
    if (!usesFirebase) return AppStorage.register(name, email, password);
    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email.trim(), password: password);
      // Only a signed-in player may read profiles, so the check happens here.
      if (await _isTakenOnline(name)) {
        await cred.user?.delete();
        return 'This nickname is already taken';
      }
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
      final name = await _nicknameFrom(
          (user.displayName?.trim().isNotEmpty ?? false)
              ? user.displayName!
              : email.split('@').first);
      await AppStorage.openSession(email, name);
      await _sync.queueProfile(uid: user.uid, name: name, email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  static bool _googleReady = false;

  /// Signs in (or creates the account on first use) with Google.
  Future<String?> signInWithGoogle() async {
    if (!usesFirebase) return 'Google sign-in needs Firebase to be configured.';
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) return 'Google sign-in failed';
      final cred = await FirebaseAuth.instance
          .signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      final user = cred.user!;
      final email = user.email ?? account.email;
      final name = await _nicknameFrom(
          (user.displayName?.trim().isNotEmpty ?? false)
              ? user.displayName!
              : email.split('@').first);
      await AppStorage.openSession(email, name);
      await _sync.queueProfile(uid: user.uid, name: name, email: email);
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return 'Google sign-in was cancelled';
      }
      return 'Google sign-in failed. Please try again.';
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
    await _signOutFirebase();
    await AppStorage.logout();
  }

  Future<void> _signOutFirebase() async {
    if (usesFirebase) {
      await FirebaseAuth.instance.signOut();
      if (_googleReady) await GoogleSignIn.instance.signOut();
    }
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
