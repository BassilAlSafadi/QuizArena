import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';

class PendingChange {
  final String id; // device-generated UUID, reused as the Firestore doc id
  final String type;
  final Map<String, dynamic> payload;
  final int attempts;
  const PendingChange(this.id, this.type, this.payload, this.attempts);
}

/// The app's own offline queue (not Firestore's built-in cache).
class PendingChangesDao {
  static const int maxAttempts = 10;
  final AppDatabase _db;
  PendingChangesDao(this._db);

  Future<void> enqueue(String id, String type, Map<String, dynamic> payload) =>
      _db.db.insert(
        'pending_changes',
        {
          'id': id,
          'type': type,
          'payload': jsonEncode(payload),
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore, // same id twice -> once
      );

  /// Oldest first, skipping changes that failed too many times.
  Future<List<PendingChange>> all() async {
    final rows = await _db.db.query('pending_changes',
        where: 'attempts < ?', whereArgs: [maxAttempts], orderBy: 'created_at ASC');
    return [
      for (final r in rows)
        PendingChange(r['id'] as String, r['type'] as String,
            jsonDecode(r['payload'] as String) as Map<String, dynamic>, r['attempts'] as int),
    ];
  }

  Future<int> count() async => Sqflite.firstIntValue(await _db.db.rawQuery(
          'SELECT COUNT(*) FROM pending_changes WHERE attempts < ?', [maxAttempts])) ??
      0;

  Future<void> remove(String id) =>
      _db.db.delete('pending_changes', where: 'id = ?', whereArgs: [id]);

  Future<void> markFailed(String id, String error) => _db.db.rawUpdate(
      'UPDATE pending_changes SET attempts = attempts + 1, last_error = ? WHERE id = ?',
      [error, id]);
}
