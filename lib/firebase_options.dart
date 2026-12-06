import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// PLACEHOLDER. Replace this file by running `flutterfire configure`
/// (Firebase project on the free Spark plan, Android app `com.quizarena.quiz_arena`).
/// Until then the app runs without Firebase: sign-in falls back to the local
/// account store and queued changes simply wait in SQLite.
class DefaultFirebaseOptions {
  static const String _placeholder = 'REPLACE_ME';

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBcdOCT523OE7_NOCbY6GkiFM1osPCk7EY',
    appId: '1:21504423699:android:867403fc3b882da0424ce6',
    messagingSenderId: '21504423699',
    projectId: 'quiz-arena-d071c',
    storageBucket: 'quiz-arena-d071c.firebasestorage.app',
  );
  static FirebaseOptions get currentPlatform => android;
  static bool get isConfigured => currentPlatform.apiKey != _placeholder;
}
