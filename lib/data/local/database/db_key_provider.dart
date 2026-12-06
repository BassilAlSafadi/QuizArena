import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Gives the SQLCipher password of the local database.
///
/// The key is random, created once on the first launch and kept in the
/// platform key store (Android Keystore) through flutter_secure_storage, so it
/// is never written in the source code or next to the database file.
class DbKeyProvider {
  static const _storageName = 'quiz_arena_db_key';

  final FlutterSecureStorage _storage;
  DbKeyProvider([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  Future<String> getKey() async {
    final saved = await _storage.read(key: _storageName);
    if (saved != null && saved.isNotEmpty) return saved;

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = base64UrlEncode(bytes);
    await _storage.write(key: _storageName, value: key);
    return key;
  }
}
