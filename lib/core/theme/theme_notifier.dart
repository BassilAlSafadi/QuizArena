import 'package:flutter/material.dart';

/// Global theme state. The ValueListenableBuilder in MyApp rebuilds the
/// MaterialApp whenever the user switches between light and dark mode.
final ValueNotifier<ThemeMode> themeNotifier =
ValueNotifier<ThemeMode>(ThemeMode.dark);
