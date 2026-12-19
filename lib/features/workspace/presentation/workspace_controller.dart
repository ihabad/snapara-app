import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../../private_storage/presentation/private_vault_session_controller.dart';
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
  bool _unlockAttemptFailed = false;

  WorkspaceStage get stage => _stage;
  WorkspaceOverview? get overview => _overview;
  bool get unlockAttemptFailed => _unlockAttemptFailed;

  void updateUnlockPrompt({required String title, required String subtitle}) {
    final repo = _repository;
    if (repo is VaultWorkspaceRepository) {
      repo.setUnlockPrompt(title: title, subtitle: subtitle);
    }
  }

  Future<void> loadForUser(String? uid, {bool interactiveUnlock = false}) async {
    if (_disposed) return;
    if (uid == null) {
      _uid = null;
      _generation++;
      _overview = null;
      _stage = WorkspaceStage.empty;
      notifyListeners();
      return;
    }
    if (!interactiveUnlock &&
        uid == _uid &&
        (_stage == WorkspaceStage.loading || _stage == WorkspaceStage.ready)) {
      return;
    }
    _uid = uid;
    final generation = ++_generation;
    _overview = null;
    _stage = WorkspaceStage.loading;
    notifyListeners();

    try {
      final result =
          interactiveUnlock && _repository is VaultWorkspaceRepository
          ? await _repository.unlockOverview(uid)
          : await _repository.loadOverview(uid);
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = result;
      _stage = WorkspaceStage.ready;
      _unlockAttemptFailed = false;
    } on OfflineAccessExpiredException {
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = null;
      _stage = WorkspaceStage.offlineExpired;
    } on StorageException catch (error) {
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = null;
      if (error.failure == StorageFailure.locked) {
        _stage = WorkspaceStage.vaultLocked;
        _unlockAttemptFailed = interactiveUnlock;
      } else {
        _stage = WorkspaceStage.error;
      }
    } catch (_) {
      if (_disposed || generation != _generation || _uid != uid) return;
      _overview = null;
      _stage = WorkspaceStage.error;
    }
    notifyListeners();
  }

  void lockFromLifecycle() {
    if (_disposed || _uid == null) return;
    if (_stage == WorkspaceStage.vaultLocked && _overview == null) return;
    _generation++;
    _overview = null;
    _unlockAttemptFailed = false;
    _stage = WorkspaceStage.vaultLocked;
    notifyListeners();
  }

  Future<void> retry() => unlockVault();

  Future<void> unlockVault() async {
    final uid = _uid;
    if (uid == null) return;
    _stage = WorkspaceStage.empty;
    await loadForUser(uid, interactiveUnlock: true);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
