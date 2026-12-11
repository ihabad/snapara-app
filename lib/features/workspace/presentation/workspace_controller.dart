import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/workspace_repository.dart';
import '../domain/workspace_section.dart';

final class WorkspaceController extends ChangeNotifier {
  WorkspaceController(this._repository);

  final WorkspaceRepository _repository;
  String? _uid;
  int _generation = 0;
  bool _disposed = false;
  WorkspaceStage _stage = WorkspaceStage.empty;
  WorkspaceOverview? _overview;

  WorkspaceStage get stage => _stage;
  WorkspaceOverview? get overview => _overview;

  Future<void> loadForUser(String? uid) async {
    if (_disposed) return;
    if (uid == null) {
      _uid = null;
      _generation++;
      _overview = null;
      _stage = WorkspaceStage.empty;
      notifyListeners();
      return;
    }
    if (uid == _uid &&
        (_stage == WorkspaceStage.loading || _stage == WorkspaceStage.ready)) {
      return;
    }
    _uid = uid;
    final generation = ++_generation;
    _overview = null;
    _stage = WorkspaceStage.loading;
    notifyListeners();

    try {
      final result = await _repository.loadOverview(uid);
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = result;
      _stage = WorkspaceStage.ready;
    } on StorageException catch (error) {
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = null;
      _stage = error.failure == StorageFailure.locked
          ? WorkspaceStage.vaultLocked
          : WorkspaceStage.error;
    } catch (_) {
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = null;
      _stage = WorkspaceStage.error;
    }
    notifyListeners();
  }

  Future<void> retry() async {
    final uid = _uid;
    if (uid == null) return;
    _stage = WorkspaceStage.empty;
    await loadForUser(uid);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
