import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../capture/domain/capture_media.dart';
import '../../private_storage/domain/private_storage.dart';
import '../data/vault_studio_repository.dart';
import '../domain/studio_models.dart';

final class ReportsController extends ChangeNotifier {
  ReportsController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final StudioRepository _repository;
  final DateTime Function() _clock;

  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _exporting = false;
  StorageFailure? _error;

  String? _journeyId;
  ReportRangePreset _preset = ReportRangePreset.last30Days;
  DateTime? _customStart;
  DateTime? _customEnd;
  CapturePose? _poseTrack;

  StudioRangeSummary? _summary;
  List<SavedStudioProject> _projects = const [];
  AutoMovieConfig? _movieConfig;
  GeneratedExportArtifact? _lastArtifact;
  ExportPrivacyOptions _privacy = const ExportPrivacyOptions();

  bool get loading => _loading;
  bool get exporting => _exporting;
  StorageFailure? get error => _error;
  ReportRangePreset get preset => _preset;
  CapturePose? get poseTrack => _poseTrack;
  DateTime? get customStart => _customStart;
  DateTime? get customEnd => _customEnd;
  StudioRangeSummary? get summary => _summary;
  List<SavedStudioProject> get savedProjects => _projects;
  AutoMovieConfig? get movieConfig => _movieConfig;
  GeneratedExportArtifact? get lastArtifact => _lastArtifact;
  ExportPrivacyOptions get privacy => _privacy;

  (DateTime start, DateTime end) effectiveDateWindow() {
    final nowLocal = _clock();
    final now = nowLocal.toUtc();
    final startOfTodayUtc = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
    ).toUtc();
    final journeyStart =
        _summary?.journey.startedAt.toUtc() ??
        now.subtract(const Duration(days: 30));
    return switch (_preset) {
      ReportRangePreset.daily => (startOfTodayUtc, now),
      ReportRangePreset.last7Days => (
        now.subtract(const Duration(days: 7)),
        now,
      ),
      ReportRangePreset.last30Days => (
        now.subtract(const Duration(days: 30)),
        now,
      ),
      ReportRangePreset.last90Days => (
        now.subtract(const Duration(days: 90)),
        now,
      ),
      ReportRangePreset.sinceStart => (
        journeyStart.isAfter(now)
            ? now.subtract(const Duration(days: 1))
            : journeyStart,
        now,
      ),
      ReportRangePreset.custom => (
        _customStart?.toUtc() ?? now.subtract(const Duration(days: 30)),
        _customEnd?.toUtc() ?? now,
      ),
    };
  }

  void seedDefaultPrivacy(ExportPrivacyOptions defaults) {
    _privacy = defaults;
    notifyListeners();
  }

  void updatePrivacy(ExportPrivacyOptions next) {
    if (_disposed) return;
    _privacy = next;
    notifyListeners();
  }

  Future<void> load({
    required String? journeyId,
    required bool includeWeight,
    DateTime? journeyStart,
  }) async {
    if (_disposed) return;
    if (journeyId == null) {
      clear();
      return;
    }
    _journeyId = journeyId;
    final generation = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final nowLocal = _clock();
      final now = nowLocal.toUtc();
      final startOfTodayUtc = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
      ).toUtc();
      final fallbackStart =
          (journeyStart ?? now.subtract(const Duration(days: 30))).toUtc();
      final (start, end) = switch (_preset) {
        ReportRangePreset.daily => (startOfTodayUtc, now),
        ReportRangePreset.last7Days => (
          now.subtract(const Duration(days: 7)),
          now,
        ),
        ReportRangePreset.last30Days => (
          now.subtract(const Duration(days: 30)),
          now,
        ),
        ReportRangePreset.last90Days => (
          now.subtract(const Duration(days: 90)),
          now,
        ),
        ReportRangePreset.sinceStart => (
          fallbackStart.isAfter(now)
              ? now.subtract(const Duration(days: 1))
              : fallbackStart,
          now,
        ),
        ReportRangePreset.custom => (
          _customStart?.toUtc() ?? now.subtract(const Duration(days: 30)),
          _customEnd?.toUtc() ?? now,
        ),
      };

      final summary = await _repository.queryRangeSummary(
        journeyId: journeyId,
        start: start,
        end: end,
        pose: _poseTrack,
        includeWeight: includeWeight,
      );
      final projects = await _repository.listSavedProjects(journeyId);
      if (_disposed || generation != _generation) return;
      _summary = summary;
      _projects = projects;
      _movieConfig = _buildCuratedConfig(summary, _movieConfig);
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Loads factual monthly data for Screen 38 (Monthly Recap) without altering
  /// the active ReportsTabView range filter.
  Future<StudioRangeSummary?> queryMonthRecap({
    required String journeyId,
    required int year,
    required int month,
    required bool includeWeight,
  }) async {
    if (_disposed) return null;
    final start = DateTime(year, month, 1).toUtc();
    final end = DateTime(year, month + 1, 0, 23, 59, 59, 999).toUtc();
    try {
      return await _repository.queryRangeSummary(
        journeyId: journeyId,
        start: start,
        end: end,
        pose: null,
        includeWeight: includeWeight,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> setRangePreset(
    ReportRangePreset preset, {
    required bool includeWeight,
    DateTime? customStart,
    DateTime? customEnd,
  }) async {
    _preset = preset;
    if (preset == ReportRangePreset.custom) {
      _customStart = customStart;
      _customEnd = customEnd;
    }
    await load(
      journeyId: _journeyId,
      includeWeight: includeWeight,
      journeyStart: _summary?.journey.startedAt,
    );
  }

  Future<void> setPoseTrack(
    CapturePose? pose, {
    required bool includeWeight,
  }) async {
    _poseTrack = pose;
    await load(
      journeyId: _journeyId,
      includeWeight: includeWeight,
      journeyStart: _summary?.journey.startedAt,
    );
  }

  void updateMovieConfig(AutoMovieConfig next) {
    if (_disposed) return;
    _movieConfig = next;
    notifyListeners();
  }

  void toggleFrameIncluded(String photoId) {
    final config = _movieConfig;
    if (config == null || _disposed) return;
    final nextFrames = [
      for (final frame in config.frames)
        if (frame.photo.id == photoId)
          frame.copyWith(included: !frame.included)
        else
          frame,
    ];
    _movieConfig = config.copyWith(frames: nextFrames);
    notifyListeners();
  }

  void moveFrame(int oldIndex, int newIndex) {
    final config = _movieConfig;
    if (config == null || _disposed) return;
    if (oldIndex < 0 ||
        oldIndex >= config.frames.length ||
        newIndex < 0 ||
        newIndex >= config.frames.length) {
      return;
    }
    final list = [...config.frames];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    _movieConfig = config.copyWith(frames: list);
    notifyListeners();
  }

  Future<GeneratedExportArtifact?> exportAutoMovie({
    required bool isPro,
    required List<Map<String, Object?>> frameSpecs,
    required int frameDurationMs,
  }) async {
    final journeyId = _journeyId;
    final config = _movieConfig;
    if (_disposed || _exporting || journeyId == null || config == null) {
      return null;
    }
    if (frameSpecs.length < 2) return null;
    final generation = ++_generation;
    _exporting = true;
    _error = null;
    notifyListeners();

    SavedStudioProject? saved;
    try {
      // Section 33.4: save project config before rendering to allow recovery
      saved = await _repository.upsertSavedProject(
        journeyId: journeyId,
        kind: config.lifeMovieMode
            ? StudioProjectKind.lifemovie
            : StudioProjectKind.automovie,
        title: config.title,
        configJson: config.encodeJson(),
        status: StudioProjectStatus.rendering,
      );

      final artifact = await _repository.renderStudioMp4(
        frames: frameSpecs,
        title: (!config.includeIntroCard || _privacy.hideIdentity)
            ? ''
            : config.title,
        style: config.style,
        aspectRatio: config.aspectRatio,
        frameDurationMs: frameDurationMs,
        watermark: !isPro,
        privacy: _privacy,
      );
      await _repository.upsertSavedProject(
        id: saved.id,
        journeyId: journeyId,
        kind: saved.kind,
        title: saved.title,
        configJson: saved.configJson,
        status: StudioProjectStatus.ready,
      );
      if (_disposed || generation != _generation) return null;
      _lastArtifact = artifact;
      _projects = await _repository.listSavedProjects(journeyId);
      return artifact;
    } on StorageException catch (e) {
      if (saved != null) {
        try {
          await _repository.upsertSavedProject(
            id: saved.id,
            journeyId: journeyId,
            kind: saved.kind,
            title: saved.title,
            configJson: saved.configJson,
            status: StudioProjectStatus.interrupted,
          );
        } catch (_) {}
      }
      if (_disposed || generation != _generation) return null;
      _error = e.failure;
      return null;
    } catch (_) {
      if (_disposed || generation != _generation) return null;
      _error = StorageFailure.unavailable;
      return null;
    } finally {
      if (!_disposed && generation == _generation) {
        _exporting = false;
        notifyListeners();
      }
    }
  }

  Future<void> cancelRender() async {
    try {
      await _repository.cancelRender();
    } on StorageException {
      // Safe best-effort cancel when host or vault is idle/locked.
    } catch (_) {
      // Ignore unexpected cancel errors.
    }
  }

  Future<GeneratedExportArtifact?> exportPdfReport({
    required bool isPro,
    required String title,
    required String rangeLabel,
    required String statsSummary,
    required String disclaimer,
    String? beforePhotoId,
    String? afterPhotoId,
    required String beforeCaption,
    required String afterCaption,
    required List<String> detailLines,
  }) async {
    final journeyId = _journeyId;
    if (_disposed || _exporting || journeyId == null) return null;
    final generation = ++_generation;
    _exporting = true;
    _error = null;
    notifyListeners();

    try {
      final artifact = await _repository.generatePdfReport(
        title: _privacy.hideIdentity ? rangeLabel : title,
        rangeLabel: rangeLabel,
        statsSummary: statsSummary,
        disclaimer: disclaimer,
        beforePhotoId: beforePhotoId,
        afterPhotoId: afterPhotoId,
        beforeCaption: beforeCaption,
        afterCaption: afterCaption,
        detailLines: detailLines,
        watermark: !isPro,
        privacy: _privacy,
      );
      await _repository.upsertSavedProject(
        journeyId: journeyId,
        kind: StudioProjectKind.report,
        title: title,
        configJson: jsonEncode({'range': rangeLabel}),
        status: StudioProjectStatus.ready,
      );
      if (_disposed || generation != _generation) return null;
      _lastArtifact = artifact;
      _projects = await _repository.listSavedProjects(journeyId);
      return artifact;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return null;
      _error = e.failure;
      return null;
    } catch (_) {
      if (_disposed || generation != _generation) return null;
      _error = StorageFailure.unavailable;
      return null;
    } finally {
      if (!_disposed && generation == _generation) {
        _exporting = false;
        notifyListeners();
      }
    }
  }

  Future<GeneratedExportArtifact?> exportShareCard({
    required bool isPro,
    required String title,
    required String beforePhotoId,
    required String afterPhotoId,
    required String beforeLabel,
    required String afterLabel,
    String? summaryLine,
  }) async {
    final journeyId = _journeyId;
    if (_disposed || _exporting || journeyId == null) return null;
    final generation = ++_generation;
    _exporting = true;
    _error = null;
    notifyListeners();

    try {
      final artifact = await _repository.generateShareCard(
        title: _privacy.hideIdentity ? '' : title,
        beforePhotoId: beforePhotoId,
        afterPhotoId: afterPhotoId,
        beforeLabel: beforeLabel,
        afterLabel: afterLabel,
        summaryLine: summaryLine,
        watermark: !isPro,
        privacy: _privacy,
      );
      await _repository.upsertSavedProject(
        journeyId: journeyId,
        kind: StudioProjectKind.shareCard,
        title: title,
        configJson: jsonEncode({'before': beforePhotoId, 'after': afterPhotoId}),
        status: StudioProjectStatus.ready,
      );
      if (_disposed || generation != _generation) return null;
      _lastArtifact = artifact;
      _projects = await _repository.listSavedProjects(journeyId);
      return artifact;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return null;
      _error = e.failure;
      return null;
    } catch (_) {
      if (_disposed || generation != _generation) return null;
      _error = StorageFailure.unavailable;
      return null;
    } finally {
      if (!_disposed && generation == _generation) {
        _exporting = false;
        notifyListeners();
      }
    }
  }

  Future<void> shareArtifact(GeneratedExportArtifact artifact) async {
    if (_disposed) return;
    final generation = _generation;
    _error = null;
    try {
      await _repository.shareExportArtifact(artifact);
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
      notifyListeners();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
      notifyListeners();
    }
  }

  Future<bool> saveArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async {
    if (_disposed) return false;
    final generation = _generation;
    _error = null;
    try {
      return await _repository.saveExportArtifactToDevice(
        artifact,
        suggestedFileName: suggestedFileName,
      );
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return false;
      _error = e.failure;
      notifyListeners();
      return false;
    } catch (_) {
      if (_disposed || generation != _generation) return false;
      _error = StorageFailure.unavailable;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveBodyProfile({
    int? ageYears,
    int? heightMillimeters,
    required bool includeWeight,
  }) async {
    if (_disposed) return false;
    final generation = ++_generation;
    _error = null;
    try {
      final showBmi = _summary?.profileSettings.showBmi ?? false;
      final repo = _repository;
      if (repo case final VaultBodyProfileStore bodyStore) {
        await bodyStore.upsertBodyProfile(
          ageYears: ageYears,
          heightMillimeters: heightMillimeters,
          showBmi: showBmi,
        );
      } else {
        await repo.upsertProfileSettings(
          heightMillimeters: heightMillimeters,
          showBmi: showBmi,
        );
      }
      if (_disposed || generation != _generation) return false;
      if (_journeyId != null) {
        await load(
          journeyId: _journeyId,
          includeWeight: includeWeight,
          journeyStart: _summary?.journey.startedAt,
        );
      }
      return true;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return false;
      _error = e.failure;
      notifyListeners();
      return false;
    } catch (_) {
      if (_disposed || generation != _generation) return false;
      _error = StorageFailure.unavailable;
      notifyListeners();
      return false;
    }
  }

  Future<void> saveProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
    required bool includeWeight,
  }) async {
    if (_disposed) return;
    final generation = ++_generation;
    _error = null;
    try {
      await _repository.upsertProfileSettings(
        heightMillimeters: heightMillimeters,
        showBmi: showBmi,
      );
      if (_disposed || generation != _generation) return;
      await load(
        journeyId: _journeyId,
        includeWeight: includeWeight,
        journeyStart: _summary?.journey.startedAt,
      );
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
      notifyListeners();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
      notifyListeners();
    }
  }

  Future<void> deleteSavedProject(String id) async {
    final journeyId = _journeyId;
    if (_disposed || journeyId == null) return;
    final generation = ++_generation;
    _error = null;
    try {
      await _repository.deleteSavedProject(id);
      if (_disposed || generation != _generation) return;
      _projects = await _repository.listSavedProjects(journeyId);
      if (!_disposed && generation == _generation) notifyListeners();
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
      notifyListeners();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
      notifyListeners();
    }
  }

  static AutoMovieConfig _buildCuratedConfig(
    StudioRangeSummary summary,
    AutoMovieConfig? prior,
  ) {
    // Exclude hash duplicates cleanly while preserving chronological order
    final seenHashes = <String>{};
    final priorMap = {
      for (final f in prior?.frames ?? const <StudioClipFrame>[])
        f.photo.id: f,
    };
    final frames = <StudioClipFrame>[];
    for (final photo in summary.photos) {
      final isDupHash = !seenHashes.add(photo.sha256);
      final old = priorMap[photo.id];
      frames.add(
        old ??
            StudioClipFrame(
              photo: photo,
              included: !isDupHash,
              durationMs: summary.photos.length > 12 ? 500 : 800,
            ),
      );
    }

    return AutoMovieConfig(
      title: prior?.title ?? summary.journey.title,
      style: prior?.style ?? StudioStyle.cinematic,
      aspectRatio: prior?.aspectRatio ?? StudioAspectRatio.vertical9x16,
      lifeMovieMode: prior?.lifeMovieMode ?? false,
      includeIntroCard: prior?.includeIntroCard ?? true,
      includeClosingComparison: prior?.includeClosingComparison ?? true,
      includeDayCounters: prior?.includeDayCounters ?? true,
      includeDates: prior?.includeDates ?? false,
      includeWeightOverlay: prior?.includeWeightOverlay ?? false,
      includeLifestyleHighlights: prior?.includeLifestyleHighlights ?? false,
      safeZoneOverlay: prior?.safeZoneOverlay ?? SafeZoneOverlay.none,
      frames: frames,
      targetDurationSeconds: prior?.targetDurationSeconds,
      transitionAudio: prior?.transitionAudio ?? false,
    );
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _loading = false;
    _exporting = false;
    _error = null;
    _journeyId = null;
    _summary = null;
    _projects = const [];
    _movieConfig = null;
    _lastArtifact = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _summary = null;
    _projects = const [];
    _movieConfig = null;
    _lastArtifact = null;
    super.dispose();
  }
}
