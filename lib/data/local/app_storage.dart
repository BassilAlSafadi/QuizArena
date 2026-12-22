import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quiz_arena/core/theme/theme_notifier.dart';

/// Small settings and the session, kept in SharedPreferences. Game data lives in
/// the encrypted SQLite database, not here.
class AppStorage {
  static const guestName = 'Guest';

  static SharedPreferences? _prefs;
  static String? currentEmail;
  static bool isGuest = false;

  /// Name shown for the player of this session.
  static String playerName = guestName;

  static bool get hasSession => currentEmail != null || isGuest;

  /// Call once before runApp.
  static Future<void> init() async {
    final prefs = _prefs = await SharedPreferences.getInstance();

    // Restore the saved theme and save every later change.
    final saved = prefs.getString('theme');
    themeNotifier.value = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.dark,
    );
    themeNotifier.removeListener(_saveTheme);
    themeNotifier.addListener(_saveTheme);

    // Restore the session, if any.
    playerName = guestName;
    currentEmail = prefs.getString('current_email');
    isGuest = prefs.getBool('guest') ?? false;
    if (currentEmail != null) {
      playerName = _users()[currentEmail]?['name'] as String? ?? guestName;
    }
  }

  static void _saveTheme() =>
      _prefs?.setString('theme', themeNotifier.value.name);

  // ---------- accounts ----------

  static String _hash(String email, String password) =>
      sha256.convert(utf8.encode('$email:$password')).toString();

  static Map<String, dynamic> _users() {
    final raw = _prefs?.getString('users');
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw));
  }

  /// True when another local account already uses this nickname.
  static bool isNicknameTaken(String nickname, {String? exceptEmail}) {
    final wanted = nickname.trim().toLowerCase();
    return _users().entries.any(
      (u) =>
          u.key != exceptEmail &&
          (u.value['name'] as String?)?.toLowerCase() == wanted,
    );
  }

  /// Returns an error message, or null on success.
  static Future<String?> register(
      String name, String email, String password) async {
    email = email.trim().toLowerCase();
    final users = _users();

    if (users.containsKey(email)) {
      return 'An account with this email already exists';
    }
    if (isNicknameTaken(name)) return 'This nickname is already taken';

    users[email] = {'name': name.trim(), 'hash': _hash(email, password)};
    await _prefs!.setString('users', jsonEncode(users));
    return null;
  }

  /// Returns an error message, or null on success.
  static Future<String?> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final user = _users()[email];

    if (user == null || user['hash'] != _hash(email, password)) {
      return 'Wrong email or password';
    }
    await _startSession(email, user['name'] as String);
    return null;
  }

  /// Opens a session for an account that lives in Firebase (no local password).
  static Future<void> openSession(String email, String name) async {
    email = email.trim().toLowerCase();
    await _saveName(email, name);
    await _startSession(email, name);
  }

  /// Plays without an account.
  static Future<void> openGuest() async {
    await logout();
    isGuest = true;
    await _prefs?.setBool('guest', true);
  }

  static Future<void> rename(String name) async {
    playerName = name.trim();
    final email = currentEmail;
    if (email != null) await _saveName(email, playerName);
  }

  static Future<void> logout() async {
    currentEmail = null;
    isGuest = false;
    playerName = guestName;
    await _prefs?.remove('current_email');
    await _prefs?.remove('guest');
  }

  static Future<void> _startSession(String email, String name) async {
    currentEmail = email;
    isGuest = false;
    playerName = name;
    await _prefs!.setString('current_email', email);
    await _prefs!.remove('guest');
  }

  static Future<void> _saveName(String email, String name) async {
    final users = _users();
    users[email] = {
      ...?(users[email] as Map<String, dynamic>?),
      'name': name.trim(),
    };
    await _prefs!.setString('users', jsonEncode(users));
  }

  // ---------- settings ----------

  static bool get voiceEnabled => _prefs?.getBool('voice') ?? true;
  static Future<void> setVoiceEnabled(bool value) async =>
      _prefs?.setBool('voice', value);

  static bool get dailyReminder => _prefs?.getBool('daily_reminder') ?? true;
  static Future<void> setDailyReminder(bool value) async =>
      _prefs?.setBool('daily_reminder', value);

  // ---------- challenge notifications already shown ----------

  static Set<String> get notifiedChallenges =>
      (_prefs?.getStringList('notified_challenges') ?? const []).toSet();

  static Future<void> setNotifiedChallenges(Set<String> ids) async =>
      _prefs?.setStringList('notified_challenges', ids.toList());
}
