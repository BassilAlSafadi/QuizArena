import 'package:flutter/material.dart';

/// Global theme state. The ValueListenableBuilder in MyApp rebuilds the
/// MaterialApp whenever the theme changes. AppStorage restores the saved choice
/// at start-up and saves every change.
final ValueNotifier<ThemeMode> themeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.dark);
