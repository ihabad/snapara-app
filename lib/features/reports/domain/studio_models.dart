import 'dart:convert';
import 'dart:ui' show Rect;

import '../../capture/domain/capture_media.dart';
import '../../journeys/domain/journey.dart';
import '../../progress/domain/progress_records.dart';
import '../../settings/domain/app_preferences.dart';

enum ReportRangePreset {
  daily,
  last7Days,
  last30Days,
  last90Days,
  sinceStart,
  custom,
}

enum StudioStyle {
  cinematic('cinematic'),
  social('social'),
  minimal('minimal');

  const StudioStyle(this.storageKey);
  final String storageKey;

  static StudioStyle fromKey(String? raw) => switch (raw) {
    'social' => StudioStyle.social,
    'minimal' => StudioStyle.minimal,
    _ => StudioStyle.cinematic,
  };
}

enum StudioAspectRatio {
  vertical9x16('9:16'),
  feed4x5('4:5'),
  wide16x9('16:9');

  const StudioAspectRatio(this.storageKey);
  final String storageKey;

  static StudioAspectRatio fromKey(String? raw) => switch (raw) {
    '4:5' => StudioAspectRatio.feed4x5,
    '16:9' => StudioAspectRatio.wide16x9,
    _ => StudioAspectRatio.vertical9x16,
  };
}

enum SafeZoneOverlay { none, tiktok, instagramReels, youtubeShorts }

enum StudioProjectKind {
  automovie('automovie'),
  lifemovie('lifemovie'),
  report('report'),
  shareCard('share_card');

  const StudioProjectKind(this.storageKey);
  final String storageKey;

  static StudioProjectKind fromKey(String? raw) => switch (raw) {
    'lifemovie' => StudioProjectKind.lifemovie,
    'report' => StudioProjectKind.report,
    'share_card' => StudioProjectKind.shareCard,
    _ => StudioProjectKind.automovie,
  };
}

enum StudioProjectStatus {
  draft('draft'),
  rendering('rendering'),
  ready('ready'),
  interrupted('interrupted');

  const StudioProjectStatus(this.storageKey);
  final String storageKey;

  static StudioProjectStatus fromKey(String? raw) => switch (raw) {
    'rendering' => StudioProjectStatus.rendering,
    'ready' => StudioProjectStatus.ready,
    'interrupted' => StudioProjectStatus.interrupted,
    _ => StudioProjectStatus.draft,
  };
}

final class ExportPrivacyOptions {
  const ExportPrivacyOptions({
    this.facePrivacyMode = FacePrivacyMode.none,
    this.hideIdentity = false,
    this.hideDates = false,
    this.hideWeight = true,
    this.manualMaskRect,
  });

  final FacePrivacyMode facePrivacyMode;
  final bool hideIdentity;
  final bool hideDates;
  final bool hideWeight;
  final Rect? manualMaskRect;

  ExportPrivacyOptions copyWith({
    FacePrivacyMode? facePrivacyMode,
    bool? hideIdentity,
    bool? hideDates,
    bool? hideWeight,
    Rect? manualMaskRect,
    bool clearManualMask = false,
  }) => ExportPrivacyOptions(
    facePrivacyMode: facePrivacyMode ?? this.facePrivacyMode,
    hideIdentity: hideIdentity ?? this.hideIdentity,
    hideDates: hideDates ?? this.hideDates,
    hideWeight: hideWeight ?? this.hideWeight,
    manualMaskRect: clearManualMask
        ? null
        : (manualMaskRect ?? this.manualMaskRect),
  );

  List<double>? encodeMaskRect() {
    final rect = manualMaskRect;
    if (rect == null) return null;
    return [rect.left, rect.top, rect.right, rect.bottom];
  }
}

final class VaultProfileSettings {
  const VaultProfileSettings({
    this.heightMillimeters,
    this.ageYears,
    this.showBmi = false,
    this.updatedAtMs = 0,
  });

  final int? heightMillimeters;
  final int? ageYears;
  final bool showBmi;
  final int updatedAtMs;
}

final class StudioRangeSummary {
  const StudioRangeSummary({
    required this.journey,
    required this.photos,
    required this.activeDays,
    required this.weights,
    required this.measurements,
    required this.nutritionCount,
    required this.sleepCount,
    required this.activityCount,
    required this.habitCompletedCount,
    required this.profileSettings,
    this.recordedCaloriesTotal,
    this.recordedSleepMinutesAvg,
    this.recordedActivityMinutesTotal,
    this.waterHabitCount,
    this.stepsHabitCount,
  });

  final Journey journey;
  final List<CapturedPhoto> photos;
  final int activeDays;
  final List<WeightRecord> weights;
  final List<MeasurementRecord> measurements;
  final int nutritionCount;
  final int sleepCount;
  final int activityCount;
  final int habitCompletedCount;
  final VaultProfileSettings profileSettings;
  final int? recordedCaloriesTotal;
  final int? recordedSleepMinutesAvg;
  final int? recordedActivityMinutesTotal;
  final int? waterHabitCount;
  final int? stepsHabitCount;

  int get totalLifestyleEntries =>
      nutritionCount + sleepCount + activityCount + habitCompletedCount;

  bool get hasAnyRecordedData =>
      photos.isNotEmpty ||
      activeDays > 0 ||
      weights.isNotEmpty ||
      measurements.isNotEmpty ||
      totalLifestyleEntries > 0 ||
      recordedCaloriesTotal != null ||
      recordedSleepMinutesAvg != null ||
      recordedActivityMinutesTotal != null ||
      waterHabitCount != null ||
      stepsHabitCount != null;
}

final class StudioClipFrame {
  const StudioClipFrame({
    required this.photo,
    required this.included,
    required this.durationMs,
    this.customCaption,
  });

  final CapturedPhoto photo;
  final bool included;
  final int durationMs;
  final String? customCaption;

  StudioClipFrame copyWith({
    bool? included,
    int? durationMs,
    String? customCaption,
  }) => StudioClipFrame(
    photo: photo,
    included: included ?? this.included,
    durationMs: durationMs ?? this.durationMs,
    customCaption: customCaption ?? this.customCaption,
  );
}

final class AutoMovieConfig {
  const AutoMovieConfig({
    required this.title,
    required this.style,
    required this.aspectRatio,
    required this.lifeMovieMode,
    required this.includeIntroCard,
    required this.includeClosingComparison,
    required this.includeDayCounters,
    required this.includeDates,
    required this.includeWeightOverlay,
    required this.includeLifestyleHighlights,
    required this.safeZoneOverlay,
    required this.frames,
    this.targetDurationSeconds,
    this.transitionAudio = false,
  });

  final String title;
  final StudioStyle style;
  final StudioAspectRatio aspectRatio;
  final bool lifeMovieMode;
  final bool includeIntroCard;
  final bool includeClosingComparison;
  final bool includeDayCounters;
  final bool includeDates;
  final bool includeWeightOverlay;
  final bool includeLifestyleHighlights;
  final SafeZoneOverlay safeZoneOverlay;
  final List<StudioClipFrame> frames;
  final int? targetDurationSeconds;
  final bool transitionAudio;

  List<StudioClipFrame> get includedFrames =>
      frames.where((f) => f.included).toList(growable: false);

  int get resolvedFrameDurationMs {
    final targetSec = targetDurationSeconds;
    if (targetSec == null || includedFrames.isEmpty) {
      return includedFrames.isEmpty ? 800 : includedFrames.first.durationMs;
    }
    return ((targetSec * 1000) / includedFrames.length).round().clamp(250, 4000);
  }

  int get estimatedDurationMs {
    if (includedFrames.isEmpty) return 0;
    if (targetDurationSeconds != null) {
      return includedFrames.length * resolvedFrameDurationMs;
    }
    return includedFrames.fold<int>(0, (sum, item) => sum + item.durationMs);
  }

  AutoMovieConfig copyWith({
    String? title,
    StudioStyle? style,
    StudioAspectRatio? aspectRatio,
    bool? lifeMovieMode,
    bool? includeIntroCard,
    bool? includeClosingComparison,
    bool? includeDayCounters,
    bool? includeDates,
    bool? includeWeightOverlay,
    bool? includeLifestyleHighlights,
    SafeZoneOverlay? safeZoneOverlay,
    List<StudioClipFrame>? frames,
    int? targetDurationSeconds,
    bool clearTargetDuration = false,
    bool? transitionAudio,
  }) => AutoMovieConfig(
    title: title ?? this.title,
    style: style ?? this.style,
    aspectRatio: aspectRatio ?? this.aspectRatio,
    lifeMovieMode: lifeMovieMode ?? this.lifeMovieMode,
    includeIntroCard: includeIntroCard ?? this.includeIntroCard,
    includeClosingComparison:
        includeClosingComparison ?? this.includeClosingComparison,
    includeDayCounters: includeDayCounters ?? this.includeDayCounters,
    includeDates: includeDates ?? this.includeDates,
    includeWeightOverlay: includeWeightOverlay ?? this.includeWeightOverlay,
    includeLifestyleHighlights:
        includeLifestyleHighlights ?? this.includeLifestyleHighlights,
    safeZoneOverlay: safeZoneOverlay ?? this.safeZoneOverlay,
    frames: frames ?? this.frames,
    targetDurationSeconds: clearTargetDuration
        ? null
        : (targetDurationSeconds ?? this.targetDurationSeconds),
    transitionAudio: transitionAudio ?? this.transitionAudio,
  );

  int get estimatedBytes =>
      max(262144, (estimatedDurationMs * 400).round());

  static int max(int a, int b) => a > b ? a : b;

  Map<String, Object?> toJson() => {
    'title': title,
    'style': style.storageKey,
    'aspectRatio': aspectRatio.storageKey,
    'lifeMovieMode': lifeMovieMode,
    'includeIntroCard': includeIntroCard,
    'includeClosingComparison': includeClosingComparison,
    'includeDayCounters': includeDayCounters,
    'includeDates': includeDates,
    'includeWeightOverlay': includeWeightOverlay,
    'includeLifestyleHighlights': includeLifestyleHighlights,
    'safeZone': safeZoneOverlay.name,
    'targetDurationSeconds': targetDurationSeconds,
    'transitionAudio': transitionAudio,
    'coverPhotoId': includedFrames.isEmpty ? null : includedFrames.last.photo.id,
    'frameIds': [
      for (final f in frames)
        {
          'id': f.photo.id,
          'included': f.included,
          'durationMs': f.durationMs,
          'caption': f.customCaption,
        },
    ],
  };

  String encodeJson() => jsonEncode(toJson());
}

final class SavedStudioProject {
  const SavedStudioProject({
    required this.id,
    required this.journeyId,
    required this.kind,
    required this.title,
    required this.configJson,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String journeyId;
  final StudioProjectKind kind;
  final String title;
  final String configJson;
  final StudioProjectStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class GeneratedExportArtifact {
  const GeneratedExportArtifact({
    required this.ticket,
    required this.byteCount,
    required this.mimeType,
    this.frameCount,
  });

  final String ticket;
  final int byteCount;
  final String mimeType;
  final int? frameCount;
}

final class StoredExportFile {
  const StoredExportFile({
    required this.ticket,
    required this.byteCount,
    required this.modifiedAt,
    required this.kind,
  });

  final String ticket;
  final int byteCount;
  final DateTime modifiedAt;
  final String kind;
}

final class StorageDiagnostics {
  const StorageDiagnostics({
    required this.originalsBytes,
    required this.thumbnailsBytes,
    required this.catalogBytes,
    required this.exportsVideoBytes,
    required this.exportsReportBytes,
    required this.tempBytes,
    required this.availableBytes,
    required this.exportFiles,
  });

  final int originalsBytes;
  final int thumbnailsBytes;
  final int catalogBytes;
  final int exportsVideoBytes;
  final int exportsReportBytes;
  final int tempBytes;
  final int availableBytes;
  final List<StoredExportFile> exportFiles;

  int get totalUsedBytes =>
      originalsBytes +
      thumbnailsBytes +
      catalogBytes +
      exportsVideoBytes +
      exportsReportBytes +
      tempBytes;
}

final class EncryptedBackupReceipt {
  const EncryptedBackupReceipt({
    required this.createdAt,
    required this.mediaCount,
    required this.byteCount,
    this.recoveryKey,
  });

  final DateTime createdAt;
  final int mediaCount;
  final int byteCount;
  final String? recoveryKey;
}

final class RestoreBackupReceipt {
  const RestoreBackupReceipt({
    required this.restoredAt,
    required this.mediaCount,
  });

  final DateTime restoredAt;
  final int mediaCount;
}

final class ZipExportReceipt {
  const ZipExportReceipt({
    required this.exportedAt,
    required this.exportedCount,
  });

  final DateTime exportedAt;
  final int exportedCount;
}

enum AccountDeletionStatus {
  deletedLocalOnlyBackendPending,
  requiresOnlineReauth,
  failedPreservedLocal,
  deletedAll,
}

final class LocalAccountDeletionOutcome {
  const LocalAccountDeletionOutcome({
    required this.status,
    required this.localVaultErased,
    required this.backendRecordsErased,
  });

  final AccountDeletionStatus status;
  final bool localVaultErased;
  final bool backendRecordsErased;
}
