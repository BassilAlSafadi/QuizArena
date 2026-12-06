import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/di/app_dependencies.dart';
import 'package:quiz_arena/data/local/app_storage.dart';
import 'package:quiz_arena/data/remote/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.init();
  await FirebaseBootstrap.init();
  final deps = await AppDependencies.create();
  deps.sync.start(); // uploads queued offline changes when online
  runApp(MultiProvider(providers: deps.providers, child: const MyApp()));
}
