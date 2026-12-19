import 'package:flutter/services.dart';

import '../../authentication/domain/account_boundary.dart';
import '../../capture/data/vault_capture_repository.dart';
import '../../capture/domain/capture_media.dart';
import '../../journeys/domain/journey.dart';
import '../../private_storage/data/android_private_vault.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../progress/domain/progress_records.dart';
import '../domain/studio_models.dart';

abstract interface class StudioRepository {
  Future<StudioRangeSummary> queryRangeSummary({
    required String journeyId,
    required DateTime start,
    required DateTime end,
    CapturePose? pose,
    required bool includeWeight,
  });

  Future<List<SavedStudioProject>> listSavedProjects(String journeyId);

  Future<SavedStudioProject> upsertSavedProject({
    String? id,
    required String journeyId,
    required StudioProjectKind kind,
    required String title,
    required String configJson,
    required StudioProjectStatus status,
  });

  Future<void> deleteSavedProject(String id);

  Future<VaultProfileSettings> readProfileSettings();

  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  });

  Future<GeneratedExportArtifact> renderStudioMp4({
    required List<Map<String, Object?>> frames,
    required String title,
    required StudioStyle style,
    required StudioAspectRatio aspectRatio,
    required int frameDurationMs,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  });

  Future<void> cancelRender();

  Future<GeneratedExportArtifact> generatePdfReport({
    required String title,
    required String rangeLabel,
    required String statsSummary,
    required String disclaimer,
    String? beforePhotoId,
    String? afterPhotoId,
    required String beforeCaption,
    required String afterCaption,
    required List<String> detailLines,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  });

  Future<GeneratedExportArtifact> generateShareCard({
    required String title,
    required String beforePhotoId,
    required String afterPhotoId,
    required String beforeLabel,
    required String afterLabel,
    String? summaryLine,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  });

  Future<void> shareExportArtifact(GeneratedExportArtifact artifact);

  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  });
}

abstract interface class VaultBodyProfileStore {
  Future<VaultProfileSettings> upsertBodyProfile({
    int? ageYears,
    int? heightMillimeters,
    required bool showBmi,
  });
}

abstract interface class BackupAndDeletionRepository {
  Future<StorageDiagnostics> loadStorageDiagnostics();

  Future<void> clearExportCache();

  Future<void> deleteExportFile(String ticket);

  Future<String?> pickBackupSaveToken(String suggestedFileName);

  Future<String?> pickBackupOpenToken();

  Future<String?> pickZipSaveToken(String suggestedFileName);

  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  });

  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  });

  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  });

  Future<void> eraseLocalVault();

  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  });
}

abstract interface class SensitiveClipboardWriter {
  Future<void> copySensitiveText(String text, {String label = 'Recovery Key'});
}

typedef RemoteAccountDeletionRunner =
    Future<RemoteAccountDeletionOutcome> Function();

final class VaultStudioAndBackupRepository
    implements
        StudioRepository,
        VaultBodyProfileStore,
        BackupAndDeletionRepository,
        SensitiveClipboardWriter {
  VaultStudioAndBackupRepository(
    this._catalog, {
    MethodChannel? mediaChannel,
    this._deleteRemoteAccount,
  }) : _media = mediaChannel ?? const MethodChannel('app.snapara/vault_media');

  final PrivateCatalogGateway _catalog;
  final MethodChannel _media;
  final RemoteAccountDeletionRunner? _deleteRemoteAccount;

  @override
  Future<StudioRangeSummary> queryRangeSummary({
    required String journeyId,
    required DateTime start,
    required DateTime end,
    CapturePose? pose,
    required bool includeWeight,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'queryStudioRangeSummary',
      {
        'journeyId': journeyId,
        'startMs': start.toUtc().millisecondsSinceEpoch,
        'endMs': end.toUtc().millisecondsSinceEpoch,
        'pose': pose?.name,
        'includeWeight': includeWeight,
      },
    );
    if (raw == null || raw['journey'] is! Map<Object?, Object?>) {
      throw const StorageException(StorageFailure.unavailable);
    }
    final journey = Journey.fromMap(raw['journey']! as Map<Object?, Object?>);
    final rawPhotos = raw['photos'] as List<Object?>? ?? const [];
    final rawWeights = raw['weights'] as List<Object?>? ?? const [];
    final rawMeasurements = raw['measurements'] as List<Object?>? ?? const [];
    final rawProfile = raw['profileSettings'] as Map<Object?, Object?>?;

    return StudioRangeSummary(
      journey: journey,
      photos: [
        for (final item in rawPhotos)
          if (item is Map<Object?, Object?>)
            VaultCaptureRepository.parseCapturedPhoto(item),
      ],
      activeDays: (raw['activeDays'] as num?)?.toInt() ?? 0,
      weights: [
        for (final item in rawWeights)
          if (item is Map<Object?, Object?>) WeightRecord.fromMap(item),
      ],
      measurements: [
        for (final item in rawMeasurements)
          if (item is Map<Object?, Object?>) MeasurementRecord.fromMap(item),
      ],
      nutritionCount: (raw['nutritionCount'] as num?)?.toInt() ?? 0,
      sleepCount: (raw['sleepCount'] as num?)?.toInt() ?? 0,
      activityCount: (raw['activityCount'] as num?)?.toInt() ?? 0,
      habitCompletedCount: (raw['habitCompletedCount'] as num?)?.toInt() ?? 0,
      recordedCaloriesTotal: (raw['recordedCaloriesTotal'] as num?)?.toInt(),
      recordedSleepMinutesAvg: (raw['recordedSleepMinutesAvg'] as num?)?.toInt(),
      recordedActivityMinutesTotal:
          (raw['recordedActivityMinutesTotal'] as num?)?.toInt(),
      waterHabitCount: (raw['waterHabitCount'] as num?)?.toInt(),
      stepsHabitCount: (raw['stepsHabitCount'] as num?)?.toInt(),
      profileSettings: _parseProfile(rawProfile),
    );
  }

  @override
  Future<List<SavedStudioProject>> listSavedProjects(String journeyId) async {
    final raw = await _catalog.invokeCatalog<List<Object?>>(
      'listStudioProjects',
      {'journeyId': journeyId},
    );
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) _parseProject(item),
    ];
  }

  @override
  Future<SavedStudioProject> upsertSavedProject({
    String? id,
    required String journeyId,
    required StudioProjectKind kind,
    required String title,
    required String configJson,
    required StudioProjectStatus status,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'upsertStudioProject',
      {
        'id': id,
        'journeyId': journeyId,
        'kind': kind.storageKey,
        'title': title,
        'configJson': configJson,
        'status': status.storageKey,
      },
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return _parseProject(raw);
  }

  @override
  Future<void> deleteSavedProject(String id) =>
      _catalog.invokeCatalog<void>('deleteStudioProject', {'id': id});

  @override
  Future<VaultProfileSettings> readProfileSettings() async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'readVaultProfileSettings',
    );
    return _parseProfile(raw);
  }

  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'upsertVaultProfileSettings',
      {'heightMillimeters': heightMillimeters, 'showBmi': showBmi},
    );
    return _parseProfile(raw);
  }

  @override
  Future<VaultProfileSettings> upsertBodyProfile({
    int? ageYears,
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'upsertVaultProfileSettings',
      {
        'heightMillimeters': heightMillimeters,
        'ageYears': ageYears,
        'showBmi': showBmi,
      },
    );
    return _parseProfile(raw);
  }

  @override
  Future<GeneratedExportArtifact> renderStudioMp4({
    required List<Map<String, Object?>> frames,
    required String title,
    required StudioStyle style,
    required StudioAspectRatio aspectRatio,
    required int frameDurationMs,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'renderStudioMp4',
      {
        'frames': frames,
        'title': title,
        'style': style.storageKey,
        'aspectRatio': aspectRatio.storageKey,
        'frameDurationMs': frameDurationMs,
        'watermark': watermark,
        'facePrivacyMode': privacy.facePrivacyMode.storageKey,
        'manualMaskRect': privacy.encodeMaskRect(),
      },
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return _parseArtifact(raw);
  }

  @override
  Future<void> cancelRender() async {
    try {
      await _catalog.invokeCatalog<void>('cancelStudioRender');
    } on StorageException {
      // Safe best-effort cancel when host/vault is already locked or idle.
    }
  }

  @override
  Future<GeneratedExportArtifact> generatePdfReport({
    required String title,
    required String rangeLabel,
    required String statsSummary,
    required String disclaimer,
    String? beforePhotoId,
    String? afterPhotoId,
    required String beforeCaption,
    required String afterCaption,
    required List<String> detailLines,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'generatePdfReport',
      {
        'title': title,
        'rangeLabel': rangeLabel,
        'statsSummary': statsSummary,
        'disclaimer': disclaimer,
        'beforePhotoId': beforePhotoId,
        'afterPhotoId': afterPhotoId,
        'beforeCaption': beforeCaption,
        'afterCaption': afterCaption,
        'detailLines': detailLines,
        'watermark': watermark,
        'facePrivacyMode': privacy.facePrivacyMode.storageKey,
        'manualMaskRect': privacy.encodeMaskRect(),
      },
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return _parseArtifact(raw);
  }

  @override
  Future<GeneratedExportArtifact> generateShareCard({
    required String title,
    required String beforePhotoId,
    required String afterPhotoId,
    required String beforeLabel,
    required String afterLabel,
    String? summaryLine,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'generateShareCard',
      {
        'title': title,
        'beforePhotoId': beforePhotoId,
        'afterPhotoId': afterPhotoId,
        'beforeLabel': beforeLabel,
        'afterLabel': afterLabel,
        'summaryLine': summaryLine,
        'watermark': watermark,
        'facePrivacyMode': privacy.facePrivacyMode.storageKey,
        'manualMaskRect': privacy.encodeMaskRect(),
      },
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return _parseArtifact(raw);
  }

  @override
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) =>
      _invokeMedia<void>('shareExportTicket', {
        'ticket': artifact.ticket,
        'mimeType': artifact.mimeType,
      });

  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async {
    final token = await _invokeMedia<String>('pickSaveDocument', {
      'fileName': suggestedFileName,
      'mimeType': artifact.mimeType,
      'operation': 'export_save',
    });
    if (token == null || token.isEmpty) return false;
    await _invokeMedia<void>('saveExportTicketToUri', {
      'ticket': artifact.ticket,
      'uriToken': token,
    });
    return true;
  }

  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'storageDiagnostics',
    );
    if (raw == null) {
      return const StorageDiagnostics(
        originalsBytes: 0,
        thumbnailsBytes: 0,
        catalogBytes: 0,
        exportsVideoBytes: 0,
        exportsReportBytes: 0,
        tempBytes: 0,
        availableBytes: 0,
        exportFiles: [],
      );
    }
    final files = raw['exportFiles'] as List<Object?>? ?? const [];
    return StorageDiagnostics(
      originalsBytes: (raw['originalsBytes'] as num?)?.toInt() ?? 0,
      thumbnailsBytes: (raw['thumbnailsBytes'] as num?)?.toInt() ?? 0,
      catalogBytes: (raw['catalogBytes'] as num?)?.toInt() ?? 0,
      exportsVideoBytes: (raw['exportsVideoBytes'] as num?)?.toInt() ?? 0,
      exportsReportBytes: (raw['exportsReportBytes'] as num?)?.toInt() ?? 0,
      tempBytes: (raw['tempBytes'] as num?)?.toInt() ?? 0,
      availableBytes: (raw['availableBytes'] as num?)?.toInt() ?? 0,
      exportFiles: [
        for (final item in files)
          if (item is Map<Object?, Object?> && item['ticket'] is String)
            StoredExportFile(
              ticket: item['ticket']! as String,
              byteCount: (item['byteCount'] as num?)?.toInt() ?? 0,
              modifiedAt: DateTime.fromMillisecondsSinceEpoch(
                (item['modifiedAtMs'] as num?)?.toInt() ?? 0,
                isUtc: true,
              ),
              kind: item['kind'] as String? ?? 'file',
            ),
      ],
    );
  }

  @override
  Future<void> clearExportCache() =>
      _catalog.invokeCatalog<void>('clearExportCache');

  @override
  Future<void> deleteExportFile(String ticket) =>
      _catalog.invokeCatalog<void>('deleteExportTicket', {'ticket': ticket});

  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) =>
      _invokeMedia<String>('pickSaveDocument', {
        'fileName': suggestedFileName,
        'mimeType': 'application/octet-stream',
        'operation': 'backup_save',
      });

  @override
  Future<String?> pickBackupOpenToken() =>
      _invokeMedia<String>('pickOpenDocument', {'operation': 'backup_restore'});

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) =>
      _invokeMedia<String>('pickSaveDocument', {
        'fileName': suggestedFileName,
        'mimeType': 'application/zip',
        'operation': 'zip_export',
      });

  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'createEncryptedBackup',
      {
        'uriToken': uriToken,
        'password': password,
        'enableRecoveryKey': enableRecoveryKey,
      },
    );
    final createdAtMs = raw?['createdAtMs'];
    if (raw == null || createdAtMs is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return EncryptedBackupReceipt(
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAtMs.toInt(),
        isUtc: true,
      ),
      mediaCount: (raw['mediaCount'] as num?)?.toInt() ?? 0,
      byteCount: (raw['byteCount'] as num?)?.toInt() ?? 0,
      recoveryKey: raw['recoveryKey'] as String?,
    );
  }

  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'restoreEncryptedBackup',
      {
        'uriToken': uriToken,
        'secret': secret,
        'usingRecoveryKey': usingRecoveryKey,
      },
    );
    final restoredAtMs = raw?['restoredAtMs'];
    if (raw == null || restoredAtMs is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return RestoreBackupReceipt(
      restoredAt: DateTime.fromMillisecondsSinceEpoch(
        restoredAtMs.toInt(),
        isUtc: true,
      ),
      mediaCount: (raw['mediaCount'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) async {
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'exportOriginalPhotosZip',
      {'uriToken': uriToken, 'journeyId': journeyId},
    );
    final exportedAtMs = raw?['exportedAtMs'];
    if (raw == null || exportedAtMs is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return ZipExportReceipt(
      exportedAt: DateTime.fromMillisecondsSinceEpoch(
        exportedAtMs.toInt(),
        isUtc: true,
      ),
      exportedCount: (raw['exportedCount'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> eraseLocalVault() =>
      _catalog.invokeCatalog<void>('eraseLocalVault');

  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async {
    if (!onlineVerified) {
      return const LocalAccountDeletionOutcome(
        status: AccountDeletionStatus.requiresOnlineReauth,
        localVaultErased: false,
        backendRecordsErased: false,
      );
    }
    final remoteDelete = _deleteRemoteAccount;
    if (remoteDelete == null) {
      await eraseLocalVault();
      return const LocalAccountDeletionOutcome(
        status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
        localVaultErased: true,
        backendRecordsErased: false,
      );
    }

    final remoteOutcome = await remoteDelete();
    switch (remoteOutcome) {
      case RemoteAccountDeletionOutcome.reauthRequired:
        return const LocalAccountDeletionOutcome(
          status: AccountDeletionStatus.requiresOnlineReauth,
          localVaultErased: false,
          backendRecordsErased: false,
        );
      case RemoteAccountDeletionOutcome.failed:
        return const LocalAccountDeletionOutcome(
          status: AccountDeletionStatus.failedPreservedLocal,
          localVaultErased: false,
          backendRecordsErased: false,
        );
      case RemoteAccountDeletionOutcome.deleted:
        var localErased = false;
        try {
          await eraseLocalVault();
          localErased = true;
        } catch (_) {
          localErased = false;
        }
        return LocalAccountDeletionOutcome(
          status: AccountDeletionStatus.deletedAll,
          localVaultErased: localErased,
          backendRecordsErased: true,
        );
    }
  }

  @override
  Future<void> copySensitiveText(
    String text, {
    String label = 'Recovery Key',
  }) async {
    try {
      await _media.invokeMethod<void>('copySensitiveText', {
        'text': text,
        'label': label,
      });
    } on MissingPluginException {
      // Fallback for headless Flutter tests without Android clipboard channel.
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      throw const StorageException(StorageFailure.unavailable);
    }
  }

  static VaultProfileSettings _parseProfile(Map<Object?, Object?>? raw) =>
      raw == null
      ? const VaultProfileSettings()
      : VaultProfileSettings(
          heightMillimeters: (raw['heightMillimeters'] as num?)?.toInt(),
          ageYears: (raw['ageYears'] as num?)?.toInt(),
          showBmi: raw['showBmi'] == true,
          updatedAtMs: (raw['updatedAt'] as num?)?.toInt() ?? 0,
        );

  Future<T?> _invokeMedia<T>(String method, [Object? arguments]) async {
    try {
      return await _media.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException {
      throw const StorageException(StorageFailure.unavailable);
    }
  }

  static SavedStudioProject _parseProject(Map<Object?, Object?> raw) {
    final id = raw['id'];
    final journeyId = raw['journeyId'];
    final title = raw['title'];
    final configJson = raw['configJson'];
    final createdAt = raw['createdAt'];
    final updatedAt = raw['updatedAt'];
    if (id is! String ||
        journeyId is! String ||
        title is! String ||
        configJson is! String ||
        createdAt is! num ||
        updatedAt is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return SavedStudioProject(
      id: id,
      journeyId: journeyId,
      kind: StudioProjectKind.fromKey(raw['kind'] as String?),
      title: title,
      configJson: configJson,
      status: StudioProjectStatus.fromKey(raw['status'] as String?),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAt.toInt(),
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        updatedAt.toInt(),
        isUtc: true,
      ),
    );
  }

  static GeneratedExportArtifact _parseArtifact(Map<Object?, Object?> raw) {
    final ticket = raw['ticket'];
    final mimeType = raw['mimeType'];
    if (ticket is! String || mimeType is! String) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return GeneratedExportArtifact(
      ticket: ticket,
      byteCount: (raw['byteCount'] as num?)?.toInt() ?? 0,
      mimeType: mimeType,
      frameCount: (raw['frameCount'] as num?)?.toInt(),
    );
  }
}
