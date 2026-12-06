import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quiz_arena/data/local/leaderboard_store.dart';
import 'package:quiz_arena/data/local/results_store.dart';
import 'package:quiz_arena/data/models/game_result.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';

class AppStorage {
  static late SharedPreferences _prefs;
  static String? currentEmail;

  /// Call once before runApp.
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    // Global leaderboard (shared by all accounts on this device)
    final lb = _prefs.getString('leaderboard');
    if (lb != null) {
      LeaderboardStore.entries.value = (jsonDecode(lb) as List)
          .map((e) => LeaderboardEntry.fromJson(e))
          .toList();
    }

    // Restore the logged-in user, if any
    currentEmail = _prefs.getString('current_email');
    if (currentEmail != null) _loadSession(currentEmail!);

    // Auto-save whenever the data changes (no other code needs edits)
    ResultsStore.results.addListener(_saveResults);
    LeaderboardStore.entries.addListener(_saveLeaderboard);
  }

  // ---------- accounts ----------

  static String _hash(String email, String password) =>
      sha256.convert(utf8.encode('$email:$password')).toString();

  static Map<String, dynamic> _users() {
    final raw = _prefs.getString('users');
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw));
  }

  /// Returns an error message, or null on success.
  static Future<String?> register(
      String name, String email, String password) async {
    email = email.trim().toLowerCase();
    final users = _users();

    if (users.containsKey(email)) {
      return 'An account with this email already exists';
    }

    users[email] = {'name': name.trim(), 'hash': _hash(email, password)};
    await _prefs.setString('users', jsonEncode(users));
    return null;
  }

  /// Returns an error message, or null on success.
  static Future<String?> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final user = _users()[email];

    if (user == null || user['hash'] != _hash(email, password)) {
      return 'Wrong email or password';
    }

    currentEmail = email;
    await _prefs.setString('current_email', email);
    _loadSession(email);
    return null;
  }

  /// Opens a session for an account that lives in Firebase (no local password).
  static Future<void> openSession(String email, String name) async {
    email = email.trim().toLowerCase();
    final users = _users();
    users[email] = {...?(users[email] as Map<String, dynamic>?), 'name': name};
    await _prefs.setString('users', jsonEncode(users));
    currentEmail = email;
    await _prefs.setString('current_email', email);
    _loadSession(email);
  }

  static Future<void> logout() async {
    currentEmail = null;
    await _prefs.remove('current_email');
    ResultsStore.results.value = [];
    LeaderboardStore.currentPlayer = LeaderboardStore.defaultPlayer;
  }

  // ---------- per-user data ----------

  static void _loadSession(String email) {
    final user = _users()[email];
    LeaderboardStore.currentPlayer =
        user?['name'] ?? LeaderboardStore.defaultPlayer;

    final raw = _prefs.getString('results_$email');
    ResultsStore.results.value = raw == null
        ? []
        : (jsonDecode(raw) as List).map((e) => GameResult.fromJson(e)).toList();
  }

  static void _saveResults() {
    if (currentEmail == null) return;
    _prefs.setString(
      'results_$currentEmail',
      jsonEncode(ResultsStore.results.value.map((r) => r.toJson()).toList()),
    );
  }

  static void _saveLeaderboard() {
    _prefs.setString(
      'leaderboard',
      jsonEncode(LeaderboardStore.entries.value.map((e) => e.toJson()).toList()),
    );
  }
}
