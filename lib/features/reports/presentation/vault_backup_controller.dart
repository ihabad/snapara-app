import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/vault_studio_repository.dart';
import '../domain/studio_models.dart';

final class VaultBackupController extends ChangeNotifier {
  VaultBackupController(this._repository);

  final BackupAndDeletionRepository _repository;
  int _diagGeneration = 0;
  int _opGeneration = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _busy = false;
  StorageFailure? _error;
  StorageFailure? _diagnosticsError;
  StorageDiagnostics? _diagnostics;

  bool get loading => _loading;
  bool get busy => _busy;
  StorageFailure? get error => _error;
  StorageFailure? get diagnosticsError => _diagnosticsError;
  StorageDiagnostics? get diagnostics => _diagnostics;

  Future<void> loadDiagnostics() async {
    if (_disposed) return;
    final generation = ++_diagGeneration;
    _loading = true;
    _diagnosticsError = null;
    notifyListeners();

    try {
      final result = await _repository.loadStorageDiagnostics();
      if (_disposed || generation != _diagGeneration) return;
      _diagnostics = result;
      _diagnosticsError = null;
    } on StorageException catch (e) {
      if (_disposed || generation != _diagGeneration) return;
      _diagnosticsError = e.failure;
    } catch (_) {
      if (_disposed || generation != _diagGeneration) return;
      _diagnosticsError = StorageFailure.unavailable;
    } finally {
      if (!_disposed && generation == _diagGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _refreshDiagnosticsQuietly(int diagGen) async {
    try {
      final result = await _repository.loadStorageDiagnostics();
      if (_disposed || diagGen != _diagGeneration) return;
      _diagnostics = result;
      _diagnosticsError = null;
    } catch (_) {
      // Keep primary backup/export outcome clean if post-op diagnostics fail.
    }
  }

  Future<void> clearTemporaryExports() => _runBusy(() async {
    await _repository.clearExportCache();
    await _refreshDiagnosticsQuietly(++_diagGeneration);
  });

  Future<void> deleteExportArtifact(String ticket) => _runBusy(() async {
    await _repository.deleteExportFile(ticket);
    await _refreshDiagnosticsQuietly(++_diagGeneration);
  });

  Future<EncryptedBackupReceipt?> createEncryptedBackup({
    required String password,
    required bool enableRecoveryKey,
    required String suggestedFileName,
  }) async {
    if (_disposed || _busy) return null;
    if (password.length < 8 || password.length > 256) {
      _error = StorageFailure.invalidMedia;
      notifyListeners();
      return null;
    }
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final token = await _repository.pickBackupSaveToken(suggestedFileName);
      if (token == null || token.isEmpty || _disposed || generation != _opGeneration) {
        return null;
      }
      final receipt = await _repository.createEncryptedBackup(
        uriToken: token,
        password: password,
        enableRecoveryKey: enableRecoveryKey,
      );
      if (_disposed || generation != _opGeneration) return null;
      await _refreshDiagnosticsQuietly(++_diagGeneration);
      return receipt;
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
      return null;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
      return null;
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<RestoreBackupReceipt?> restoreEncryptedBackup({
    required String secret,
    required bool usingRecoveryKey,
    String? prePickedToken,
  }) async {
    if (_disposed || _busy) return null;
    if (secret.trim().isEmpty || secret.length > 256) {
      _error = StorageFailure.invalidMedia;
      notifyListeners();
      return null;
    }
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final token =
          prePickedToken ?? await _repository.pickBackupOpenToken();
      if (token == null || token.isEmpty || _disposed || generation != _opGeneration) {
        return null;
      }
      final receipt = await _repository.restoreEncryptedBackup(
        uriToken: token,
        secret: secret,
        usingRecoveryKey: usingRecoveryKey,
      );
      if (_disposed || generation != _opGeneration) return null;
      await _refreshDiagnosticsQuietly(++_diagGeneration);
      return receipt;
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
      return null;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
      return null;
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<ZipExportReceipt?> exportOriginalPhotosZip({
    required String suggestedFileName,
    String? journeyId,
  }) async {
    if (_disposed || _busy) return null;
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final token = await _repository.pickZipSaveToken(suggestedFileName);
      if (token == null || token.isEmpty || _disposed || generation != _opGeneration) {
        return null;
      }
      final receipt = await _repository.exportOriginalPhotosZip(
        uriToken: token,
        journeyId: journeyId,
      );
      return receipt;
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
      return null;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
      return null;
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> copyRecoveryKey(String key) async {
    if (_disposed || key.isEmpty) return false;
    try {
      if (_repository case final SensitiveClipboardWriter writer) {
        await writer.copySensitiveText(key);
      } else {
        await Clipboard.setData(ClipboardData(text: key));
      }
      return true;
    } on StorageException catch (e) {
      if (!_disposed) {
        _error = e.failure;
        notifyListeners();
      }
      return false;
    } catch (_) {
      if (!_disposed) {
        _error = StorageFailure.unavailable;
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> eraseLocalVault() async {
    if (_disposed || _busy) return false;
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.eraseLocalVault();
      if (_disposed || generation != _opGeneration) return false;
      _diagnostics = null;
      _diagnosticsError = null;
      return true;
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
      return false;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
      return false;
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<LocalAccountDeletionOutcome?> requestAccountDeletion({
    required bool onlineVerified,
  }) async {
    if (_disposed || _busy) return null;
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final outcome = await _repository.requestAccountDeletion(
        onlineVerified: onlineVerified,
      );
      if (_disposed || generation != _opGeneration) return null;
      if (outcome.localVaultErased) {
        _diagnostics = null;
        _diagnosticsError = null;
      }
      return outcome;
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
      return null;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
      return null;
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_disposed || _busy) return;
    final generation = ++_opGeneration;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on StorageException catch (e) {
      if (!_disposed && generation == _opGeneration) _error = e.failure;
    } catch (_) {
      if (!_disposed && generation == _opGeneration) {
        _error = StorageFailure.unavailable;
      }
    } finally {
      if (!_disposed && generation == _opGeneration) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  void clear() {
    if (_disposed) return;
    _diagGeneration++;
    _opGeneration++;
    _loading = false;
    _busy = false;
    _error = null;
    _diagnosticsError = null;
    _diagnostics = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _diagGeneration++;
    _opGeneration++;
    _diagnosticsError = null;
    _diagnostics = null;
    super.dispose();
  }
}
