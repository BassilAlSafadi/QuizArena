import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/di/app_dependencies.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/voice_service.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.init(); // restores the theme before the first frame
  runApp(const MyApp(ready: false)); // splash screen while starting up

  final splash = Future<void>.delayed(const Duration(milliseconds: 1200));
  final providers = await _startServices();
  await splash;
  runApp(MultiProvider(providers: providers, child: const MyApp()));
}

Future<List<SingleChildWidget>> _startServices() async {
  await FirebaseBootstrap.init();
  final deps = await AppDependencies.create();
  deps.sync.start(); // uploads queued offline changes when online

  final notifications = NotificationService();
  final voice = VoiceService()..enabled.value = AppStorage.voiceEnabled;
  try {
    await notifications.init(dailyReminder: AppStorage.dailyReminder);
    await voice.init();
  } catch (_) {
    // Never block the app if a device lacks TTS or notification support.
  }

  return [
    ...deps.providers,
    Provider<NotificationService>.value(value: notifications),
    Provider<VoiceService>.value(value: voice),
  ];
}
