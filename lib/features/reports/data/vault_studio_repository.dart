import 'package:flutter/services.dart';

import '../../capture/data/vault_capture_repository.dart';
import '../../capture/domain/capture_media.dart';
import '../../journeys/domain/journey.dart';
import '../../private_storage/data/android_private_vault.dart';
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

final class VaultStudioAndBackupRepository
    implements StudioRepository, BackupAndDeletionRepository {
  VaultStudioAndBackupRepository(
    this._catalog, {
    MethodChannel? mediaChannel,
  }) : _media = mediaChannel ?? const MethodChannel('app.snapara/vault_media');

  final PrivateCatalogGateway _catalog;
  final MethodChannel _media;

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
    if (raw == null) {
      throw StateError('Missing studio summary');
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
    if (raw == null) throw StateError('Failed saving studio project');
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
    if (raw == null) throw StateError('MP4 render returned empty result');
    return _parseArtifact(raw);
  }

  @override
  Future<void> cancelRender() =>
      _catalog.invokeCatalog<void>('cancelStudioRender');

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
    if (raw == null) throw StateError('PDF generation returned empty result');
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
    if (raw == null) throw StateError('Share card returned empty result');
    return _parseArtifact(raw);
  }

  @override
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) =>
      _media.invokeMethod<void>('shareExportTicket', {
        'ticket': artifact.ticket,
        'mimeType': artifact.mimeType,
      });

  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async {
    final token = await _media.invokeMethod<String>('pickSaveDocument', {
      'fileName': suggestedFileName,
      'mimeType': artifact.mimeType,
    });
    if (token == null || token.isEmpty) return false;
    await _media.invokeMethod<void>('saveExportTicketToUri', {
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
          if (item is Map<Object?, Object?>)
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
      _media.invokeMethod<String>('pickSaveDocument', {
        'fileName': suggestedFileName,
        'mimeType': 'application/octet-stream',
      });

  @override
  Future<String?> pickBackupOpenToken() =>
      _media.invokeMethod<String>('pickOpenDocument');

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) =>
      _media.invokeMethod<String>('pickSaveDocument', {
        'fileName': suggestedFileName,
        'mimeType': 'application/zip',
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
    if (raw == null) throw StateError('Backup creation failed');
    return EncryptedBackupReceipt(
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (raw['createdAtMs'] as num).toInt(),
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
    if (raw == null) throw StateError('Backup restore failed');
    return RestoreBackupReceipt(
      restoredAt: DateTime.fromMillisecondsSinceEpoch(
        (raw['restoredAtMs'] as num).toInt(),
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
    if (raw == null) throw StateError('ZIP export failed');
    return ZipExportReceipt(
      exportedAt: DateTime.fromMillisecondsSinceEpoch(
        (raw['exportedAtMs'] as num).toInt(),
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
    await eraseLocalVault();
    // Remote Cloud Function / Firestore deletion endpoint requires deployed staging IAM & D-05.5 endpoint.
    return const LocalAccountDeletionOutcome(
      status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
      localVaultErased: true,
      backendRecordsErased: false,
    );
  }

  static VaultProfileSettings _parseProfile(Map<Object?, Object?>? raw) =>
      raw == null
      ? const VaultProfileSettings()
      : VaultProfileSettings(
          heightMillimeters: (raw['heightMillimeters'] as num?)?.toInt(),
          showBmi: raw['showBmi'] == true,
          updatedAtMs: (raw['updatedAt'] as num?)?.toInt() ?? 0,
        );

  static SavedStudioProject _parseProject(Map<Object?, Object?> raw) =>
      SavedStudioProject(
        id: raw['id']! as String,
        journeyId: raw['journeyId']! as String,
        kind: StudioProjectKind.fromKey(raw['kind'] as String?),
        title: raw['title']! as String,
        configJson: raw['configJson']! as String,
        status: StudioProjectStatus.fromKey(raw['status'] as String?),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (raw['createdAt']! as num).toInt(),
          isUtc: true,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (raw['updatedAt']! as num).toInt(),
          isUtc: true,
        ),
      );

  static GeneratedExportArtifact _parseArtifact(Map<Object?, Object?> raw) =>
      GeneratedExportArtifact(
        ticket: raw['ticket']! as String,
        byteCount: (raw['byteCount'] as num?)?.toInt() ?? 0,
        mimeType: raw['mimeType']! as String,
        frameCount: (raw['frameCount'] as num?)?.toInt(),
      );
}
