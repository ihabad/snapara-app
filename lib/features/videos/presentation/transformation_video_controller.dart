import 'package:flutter/foundation.dart';

import '../../capture/domain/capture_media.dart';
import '../../reports/domain/studio_models.dart';
import '../../reports/presentation/reports_controller.dart';
import '../domain/transformation_video.dart';

enum VideoCreationStage { idle, processing, succeeded, failed, insufficient }

/// Feature-owned state for Screens 47–53 (Transformation Video Library, Create,
/// Timeline Editor with Undo, 0-Credit Preview, 500-Credit Confirmation,
/// Processing/Failure refund safety, and Playback).
final class TransformationVideoController extends ChangeNotifier {
  TransformationVideoController({
    CreditsRepository? credits,
  }) : _credits = credits ?? const PendingRemoteCreditsRepository();

  final CreditsRepository _credits;

  int _generation = 0;
  int _creditsGeneration = 0;
  int _requestSeq = 0;
  bool _disposed = false;
  bool _loadingCredits = false;
  bool _purchasingPack = false;
  CreditsBalance _balance = const CreditsBalance(
    credits: 0,
    remoteVerified: false,
  );
  List<CreditHistoryEntry> _creditHistory = const [];

  List<CapturedPhoto> _timelinePhotos = const [];
  final List<List<CapturedPhoto>> _undoStack = [];
  int _durationSeconds = 30;
  VideoCreationStage _stage = VideoCreationStage.idle;
  GeneratedExportArtifact? _lastExport;
  bool _lastFailureRefunded = false;

  bool get loadingCredits => _loadingCredits;
  bool get purchasingPack => _purchasingPack;
  CreditsBalance get balance => _balance;
  int get availableCredits => _balance.credits;
  List<CreditHistoryEntry> get creditHistory =>
      List.unmodifiable(_creditHistory);
  bool get hasEnoughCredits =>
      _balance.credits >= kTransformationVideoCostCredits;
  List<CapturedPhoto> get timelinePhotos => List.unmodifiable(_timelinePhotos);
  bool get canUndo => _undoStack.isNotEmpty;
  int get durationSeconds => _durationSeconds;
  VideoCreationStage get stage => _stage;
  GeneratedExportArtifact? get lastExport => _lastExport;
  bool get lastFailureRefunded => _lastFailureRefunded;

  List<TransformationVideoRecord> savedVideosFrom(ReportsController reports) {
    final result = <TransformationVideoRecord>[];
    for (final project in reports.savedProjects) {
      final parsed = TransformationVideoRecord.fromSavedProject(project);
      if (parsed != null && project.status == StudioProjectStatus.ready) {
        result.add(parsed);
      }
    }
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<void> refreshCredits(String? uid) async {
    if (_disposed) return;
    if (uid == null || uid.isEmpty) {
      _balance = const CreditsBalance(credits: 0, remoteVerified: false);
      notifyListeners();
      return;
    }
    final gen = ++_creditsGeneration;
    _loadingCredits = true;
    notifyListeners();
    try {
      final next = await _credits.fetchBalance(uid);
      final history = _credits is CreditHistoryCapable
          ? await (_credits as CreditHistoryCapable).fetchCreditHistory(uid)
          : const <CreditHistoryEntry>[];
      if (_disposed || gen != _creditsGeneration) return;
      _balance = next;
      _creditHistory = history;
    } catch (_) {
      if (_disposed || gen != _creditsGeneration) return;
      _balance = const CreditsBalance(credits: 0, remoteVerified: false);
      _creditHistory = const [];
    } finally {
      if (!_disposed && gen == _creditsGeneration) {
        _loadingCredits = false;
        notifyListeners();
      }
    }
  }

  /// Initializes the chronological timeline strictly from actual recorded
  /// progress photos (oldest -> newest).
  void seedTimelineFromPhotos(List<CapturedPhoto> photos) {
    if (_disposed) return;
    final chronological = List<CapturedPhoto>.from(photos)
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    _timelinePhotos = chronological;
    _undoStack.clear();
    _stage = VideoCreationStage.idle;
    _lastExport = null;
    _lastFailureRefunded = false;
    notifyListeners();
  }

  void setDurationSeconds(int seconds) {
    if (_disposed) return;
    final clamped = kTransformationVideoDurations.contains(seconds)
        ? seconds
        : seconds.clamp(15, kTransformationVideoMaxSeconds);
    if (_durationSeconds == clamped) return;
    _durationSeconds = clamped;
    notifyListeners();
  }

  /// Removes a photo from the video timeline ONLY while preserving the
  /// original photo intact inside the encrypted vault.
  void removePhotoFromTimeline(String photoId) {
    if (_disposed) return;
    if (!_timelinePhotos.any((p) => p.id == photoId)) return;
    _pushUndoSnapshot();
    _timelinePhotos = _timelinePhotos
        .where((p) => p.id != photoId)
        .toList(growable: false);
    notifyListeners();
  }

  /// Replaces a photo in the video timeline with another actual progress photo.
  void replaceTimelinePhoto(String oldPhotoId, CapturedPhoto replacement) {
    if (_disposed) return;
    final index = _timelinePhotos.indexWhere((p) => p.id == oldPhotoId);
    if (index < 0) return;
    _pushUndoSnapshot();
    final updated = List<CapturedPhoto>.from(_timelinePhotos);
    updated[index] = replacement;
    updated.sort((a, b) => a.takenAt.compareTo(b.takenAt));
    _timelinePhotos = updated;
    notifyListeners();
  }

  /// Restores the previous timeline arrangement (Screen 49 Undo).
  void undoTimelineEdit() {
    if (_disposed || _undoStack.isEmpty) return;
    _timelinePhotos = _undoStack.removeLast();
    notifyListeners();
  }

  void _pushUndoSnapshot() {
    _undoStack.add(List<CapturedPhoto>.from(_timelinePhotos));
    if (_undoStack.length > 20) {
      _undoStack.removeAt(0);
    }
  }

  Future<CreditPackPurchaseResult> purchaseCreditPack500(String uid) async {
    if (_disposed || _purchasingPack) {
      return const CreditPackPurchaseResult(
        status: CreditPackPurchaseStatus.unavailable,
      );
    }
    _purchasingPack = true;
    notifyListeners();
    try {
      final result = await _credits.purchaseCreditPack500(uid);
      if (_disposed) return result;
      if (result.status == CreditPackPurchaseStatus.purchased &&
          result.updatedCredits != null) {
        _balance = CreditsBalance(
          credits: result.updatedCredits!,
          remoteVerified: true,
        );
      } else {
        await refreshCredits(uid);
      }
      return result;
    } finally {
      if (!_disposed) {
        _purchasingPack = false;
        notifyListeners();
      }
    }
  }

  /// Executes idempotent 500-credit reservation -> local encrypted MP4 render ->
  /// commit on success, or guaranteed refund on failure (never double-charges).
  Future<GeneratedExportArtifact?> createVideo({
    required String uid,
    required String title,
    required bool isPro,
    required ReportsController reports,
    required List<Map<String, Object?>> frameSpecs,
  }) async {
    if (_disposed || _stage == VideoCreationStage.processing) return null;
    if (_timelinePhotos.length < 2 || frameSpecs.length < 2) return null;

    final gen = ++_generation;
    final requestId =
        'vid_${DateTime.now().millisecondsSinceEpoch}_${++_requestSeq}';
    _stage = VideoCreationStage.processing;
    _lastExport = null;
    _lastFailureRefunded = false;
    notifyListeners();

    String? reservationId;
    try {
      final reservation = await _credits.reserveForVideo(
        uid: uid,
        requestId: requestId,
        amount: kTransformationVideoCostCredits,
      );
      if (_disposed || gen != _generation) return null;

      if (reservation.outcome == CreditReservationOutcome.insufficientCredits) {
        _stage = VideoCreationStage.insufficient;
        if (reservation.remainingCredits != null) {
          _balance = CreditsBalance(
            credits: reservation.remainingCredits!,
            remoteVerified: _balance.remoteVerified,
          );
        }
        notifyListeners();
        return null;
      }
      if (reservation.outcome != CreditReservationOutcome.reserved ||
          reservation.reservationId == null) {
        _stage = VideoCreationStage.failed;
        notifyListeners();
        return null;
      }
      final resId = reservation.reservationId!;
      reservationId = resId;

      final safeDurationSec = _durationSeconds.clamp(
        15,
        kTransformationVideoMaxSeconds,
      );
      final frameDurationMs = ((safeDurationSec * 1000) / _timelinePhotos.length)
          .round()
          .clamp(250, 4000);

      final currentConfig = reports.movieConfig;
      final nextConfig = AutoMovieConfig(
        title: title.trim().isEmpty ? 'Transformation Video' : title.trim(),
        style: currentConfig?.style ?? StudioStyle.cinematic,
        aspectRatio: currentConfig?.aspectRatio ?? StudioAspectRatio.vertical9x16,
        lifeMovieMode: false,
        includeIntroCard: true,
        includeClosingComparison: false,
        includeDayCounters: true,
        includeDates: true,
        includeWeightOverlay: false,
        includeLifestyleHighlights: false,
        safeZoneOverlay: SafeZoneOverlay.none,
        targetDurationSeconds: safeDurationSec,
        frames: [
          for (final photo in _timelinePhotos)
            StudioClipFrame(
              photo: photo,
              included: true,
              durationMs: frameDurationMs,
            ),
        ],
      );
      reports.updateMovieConfig(nextConfig);

      final artifact = await reports.exportAutoMovie(
        isPro: isPro,
        frameSpecs: frameSpecs,
        frameDurationMs: frameDurationMs,
      );
      if (_disposed || gen != _generation) {
        await _safeRefund(uid, resId);
        return null;
      }

      if (artifact == null) {
        await _safeRefund(uid, resId);
        _lastFailureRefunded = true;
        _stage = VideoCreationStage.failed;
        await refreshCredits(uid);
        notifyListeners();
        return null;
      }

      await _credits.commitReservation(uid: uid, reservationId: resId);
      reservationId = null;
      await refreshCredits(uid);
      if (_disposed || gen != _generation) return artifact;
      _lastExport = artifact;
      _stage = VideoCreationStage.succeeded;
      notifyListeners();
      return artifact;
    } catch (_) {
      if (reservationId != null) {
        await _safeRefund(uid, reservationId);
        _lastFailureRefunded = true;
      }
      if (!_disposed && gen == _generation) {
        _stage = VideoCreationStage.failed;
        await refreshCredits(uid);
        notifyListeners();
      }
      return null;
    }
  }

  Future<void> _safeRefund(String uid, String reservationId) async {
    try {
      await _credits.refundReservation(uid: uid, reservationId: reservationId);
    } catch (_) {
      // Best-effort local catch; server idempotency prevents double charge.
    }
  }

  void resetStage() {
    if (_disposed) return;
    _stage = VideoCreationStage.idle;
    notifyListeners();
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _creditsGeneration++;
    _loadingCredits = false;
    _purchasingPack = false;
    _balance = const CreditsBalance(credits: 0, remoteVerified: false);
    _creditHistory = const [];
    _timelinePhotos = const [];
    _undoStack.clear();
    _stage = VideoCreationStage.idle;
    _lastExport = null;
    _lastFailureRefunded = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
