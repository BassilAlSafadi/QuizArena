import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:quiz_arena/firebase_options.dart';

/// Initialises Firebase once. [ready] is false when the project is not
/// configured yet (see `firebase_options.dart`) or initialisation failed.
class FirebaseBootstrap {
  static bool ready = false;

  static Future<void> init() async {
    if (!DefaultFirebaseOptions.isConfigured) {
      debugPrint('Firebase not configured: running with local fallback.');
      return;
    }
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      ready = true;
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }
}
