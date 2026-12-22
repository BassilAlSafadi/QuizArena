import 'package:flutter/foundation.dart';
import 'package:quiz_arena/core/errors/app_exceptions.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';

/// The player's question packs and the shared ones.
class PacksViewModel extends ChangeNotifier {
  final PackRepository _repository;
  PacksViewModel(this._repository);

  List<QuestionPack> mine = const [];
  List<SharedPack> shared = const [];
  String? sharedError;
  bool isLoadingShared = false;
  bool _disposed = false;

  Future<void> load() async {
    mine = await _repository.myPacks();
    _notify();
  }

  Future<void> loadShared() async {
    isLoadingShared = true;
    sharedError = null;
    _notify();
    try {
      shared = await _repository.sharedPacks();
    } on AppException catch (e) {
      sharedError = e.message;
    } catch (_) {
      sharedError = 'Could not load shared packs. Check your connection.';
    } finally {
      isLoadingShared = false;
      _notify();
    }
  }

  Future<void> delete(QuestionPack pack) async {
    await _repository.delete(pack.id);
    await load();
  }

  /// Returns a message describing what happened.
  Future<String> share(QuestionPack pack) async {
    try {
      await _repository.share(pack);
      await load();
      await loadShared();
      return '"${pack.title}" is now shared';
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not share the pack. Check your connection.';
    }
  }

  Future<String> import(SharedPack pack) async {
    try {
      await _repository.import(pack);
      await load();
      return '"${pack.title}" added to your packs';
    } on AppException catch (e) {
      return e.message;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
