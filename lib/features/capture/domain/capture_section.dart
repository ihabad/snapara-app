import 'dart:async';

import 'package:flutter/foundation.dart';

import 'capture_media.dart';

enum CaptureStage {
  loading,
  permission,
  denied,
  blocked,
  unavailable,
  preview,
  countdown,
  taking,
  review,
  saving,
  interrupted,
  failed,
}

final class CaptureSession extends ChangeNotifier {
  CaptureSession(
    this._driver,
    this._library,
    this.journey, {
    Future<void> Function(Duration)? wait,
  }) : _wait = wait ?? Future<void>.delayed;

  final CaptureDriver _driver;
  final CaptureLibrary _library;
  final String journey;
  final Future<void> Function(Duration) _wait;
  int _generation = 0;
  bool _disposed = false;

  CaptureStage stage = CaptureStage.loading;
  CameraFacing facing = CameraFacing.rear;
  CapturePose pose = CapturePose.front;
  int timer = 0;
  int seconds = 0;
  bool guides = true;
  double ghost = 0;
  CaptureRequest? pending;
  CapturedPhoto? saved;

  SamplePhoto get preview =>
      facing == CameraFacing.front ? SamplePhoto.first : SamplePhoto.second;

  void _show(CaptureStage next) {
    stage = next;
    notifyListeners();
  }

  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> initialize({bool requestAccess = false}) async {
    final generation = ++_generation;
    _discardPending();
    _show(CaptureStage.loading);
    try {
      final access = await _driver.initialize(
        facing,
        requestAccess: requestAccess,
      );
      if (!_current(generation)) return;
      _show(switch (access) {
        CameraAccess.ready => CaptureStage.preview,
        CameraAccess.permission => CaptureStage.permission,
        CameraAccess.denied => CaptureStage.denied,
        CameraAccess.blocked => CaptureStage.blocked,
        CameraAccess.unavailable => CaptureStage.unavailable,
      });
    } catch (_) {
      if (_current(generation)) _show(CaptureStage.unavailable);
    }
  }

  Future<void> flip() async {
    if (stage != CaptureStage.preview) return;
    facing = facing == CameraFacing.front
        ? CameraFacing.rear
        : CameraFacing.front;
    await initialize();
  }

  void choosePose(CapturePose value) {
    if (stage != CaptureStage.preview) return;
    pose = value;
    notifyListeners();
  }

  void toggleGuides() {
    guides = !guides;
    notifyListeners();
  }

  void setGhost(double value) {
    ghost = value.clamp(0, .6).toDouble();
    notifyListeners();
  }

  void setTimer(int value) {
    if (!const [0, 3, 5, 10].contains(value)) return;
    timer = value;
    notifyListeners();
  }

  Future<void> shutter() async {
    if (stage != CaptureStage.preview) return;
    final generation = ++_generation;
    try {
      for (var remaining = timer; remaining > 0; remaining--) {
        seconds = remaining;
        _show(CaptureStage.countdown);
        await _wait(const Duration(seconds: 1));
        if (!_current(generation)) return;
      }
      _show(CaptureStage.taking);
      final sample = await _driver.capture(facing);
      if (!_current(generation)) return;
      pending = (
        journey: journey,
        pose: pose,
        photo: sample,
        takenAt: DateTime.now().toUtc(),
      );
      _show(CaptureStage.review);
    } catch (_) {
      if (_current(generation)) _show(CaptureStage.failed);
    }
  }

  void retake() {
    if (stage == CaptureStage.saving) return;
    ++_generation;
    _discardPending();
    saved = null;
    _show(CaptureStage.preview);
  }

  void cancelCountdown() {
    if (stage == CaptureStage.countdown) retake();
  }

  Future<void> save() async {
    final request = pending;
    if (request == null ||
        (stage != CaptureStage.review && stage != CaptureStage.failed)) {
      return;
    }
    final generation = ++_generation;
    _show(CaptureStage.saving);
    try {
      final result = await _library.saveSample(request);
      if (!_current(generation)) return;
      pending = null;
      saved = result;
      _show(CaptureStage.preview);
    } catch (_) {
      if (_current(generation)) _show(CaptureStage.failed);
    }
  }

  void interrupt() {
    if (stage == CaptureStage.interrupted) return;
    ++_generation;
    _discardPending();
    saved = null;
    _show(CaptureStage.interrupted);
    unawaited(_driver.close().onError((_, _) {}));
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _discardPending();
    unawaited(_driver.close().onError((_, _) {}));
    super.dispose();
  }

  void _discardPending() {
    final library = _library;
    final photo = pending?.photo;
    pending = null;
    if (library is NativeMediaLibrary && photo is NativePhoto) {
      unawaited(library.discard(photo).onError((_, _) {}));
    }
  }
}

enum ImportStatus { pending, processing, imported, duplicate, failed, skipped }

final class CaptureBatch extends ChangeNotifier {
  CaptureBatch(this._library);

  final CaptureLibrary _library;
  bool running = false;
  bool cancelled = false;
  bool _disposed = false;
  final _results = <CaptureInput, ImportStatus>{};
  final _requests = <CaptureInput, CaptureRequest>{};
  int get finished => _results.values
      .where(
        (state) =>
            state == ImportStatus.imported ||
            state == ImportStatus.duplicate ||
            state == ImportStatus.failed,
      )
      .length;
  int get failed => _count(ImportStatus.failed);
  int get duplicates => _count(ImportStatus.duplicate);
  int get imported => _count(ImportStatus.imported);
  int get skipped => _count(ImportStatus.skipped);
  int get total => _results.length;
  bool get retryable => _results.entries.any(
    (entry) =>
        entry.key is! UnavailablePick &&
        (entry.value == ImportStatus.failed ||
            entry.value == ImportStatus.skipped),
  );
  ImportStatus? resultFor(CaptureInput photo) => _results[photo];

  int _count(ImportStatus status) =>
      _results.values.where((value) => value == status).length;

  Future<void> start(List<CaptureRequest> reviewed) async {
    if (running || _disposed || reviewed.isEmpty || reviewed.length > 16) {
      return;
    }
    _requests
      ..clear()
      ..addEntries(reviewed.map((request) => MapEntry(request.photo, request)));
    _results
      ..clear()
      ..addEntries(
        _requests.keys.map((photo) => MapEntry(photo, ImportStatus.pending)),
      );
    await _run(_requests.keys);
  }

  Future<void> retry() async {
    if (running || _disposed) return;
    final retryable = _results.entries
        .where(
          (entry) =>
              entry.key is! UnavailablePick &&
              (entry.value == ImportStatus.failed ||
                  entry.value == ImportStatus.skipped),
        )
        .map((entry) => entry.key)
        .toList();
    if (retryable.isEmpty) return;
    for (final photo in retryable) {
      _results[photo] = ImportStatus.pending;
    }
    await _run(retryable);
  }

  Future<void> _run(Iterable<CaptureInput> batch) async {
    running = true;
    cancelled = false;
    notifyListeners();
    try {
      for (final photo in batch) {
        if (_disposed) break;
        if (cancelled) {
          _results[photo] = ImportStatus.skipped;
          continue;
        }
        _results[photo] = ImportStatus.processing;
        notifyListeners();
        try {
          final saved = await _library.saveSample(_requests[photo]!);
          _results[photo] = saved.duplicate
              ? ImportStatus.duplicate
              : ImportStatus.imported;
        } catch (_) {
          _results[photo] = ImportStatus.failed;
        }
        if (!_disposed) notifyListeners();
      }
    } finally {
      running = false;
      if (!_disposed) notifyListeners();
    }
  }

  void cancel() {
    if (!running || cancelled) return;
    cancelled = true;
    notifyListeners();
  }

  void clear() {
    if (running) return;
    _requests.clear();
    _results.clear();
    cancelled = false;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
