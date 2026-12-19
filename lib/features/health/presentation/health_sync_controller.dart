import 'package:flutter/foundation.dart';

import '../domain/health_sync.dart';

/// Feature-owned state for Screens 31–32 (Health Sync & Health Data Permissions).
/// Clears in-memory synced health metrics on lock, sign-out, or account switch.
final class HealthSyncController extends ChangeNotifier {
  HealthSyncController(this._repository, {TargetPlatform? platformOverride})
    : _snapshot = HealthSyncSnapshot.unavailable(
        platformOverride ?? defaultTargetPlatform,
      );

  final HealthSyncRepository _repository;

  int _generation = 0;
  bool _disposed = false;
  bool _busy = false;
  bool _loaded = false;
  HealthSyncSnapshot _snapshot;
  HealthRangeMetrics _rangeMetrics = const HealthRangeMetrics();

  bool get busy => _busy;
  bool get loaded => _loaded;
  HealthSyncSnapshot get snapshot => _snapshot;
  HealthRangeMetrics get rangeMetrics => _rangeMetrics;
  bool get isConnected => _snapshot.status == HealthConnectionStatus.connected;

  Future<void> refresh() async {
    if (_disposed) return;
    final gen = ++_generation;
    _busy = true;
    notifyListeners();
    try {
      final next = await _repository.loadStatus();
      if (_disposed || gen != _generation) return;
      _snapshot = next;
      _loaded = true;
    } finally {
      if (!_disposed && gen == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> connect(Set<HealthDataCategory> categories) async {
    if (_disposed || _busy) return;
    final gen = ++_generation;
    _busy = true;
    notifyListeners();
    try {
      final next = await _repository.connect(categories);
      if (_disposed || gen != _generation) return;
      _snapshot = next;
      _loaded = true;
    } finally {
      if (!_disposed && gen == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> requestPermissions(Set<HealthDataCategory> categories) async {
    if (_disposed || _busy) return;
    final gen = ++_generation;
    _busy = true;
    notifyListeners();
    try {
      final next = await _repository.requestPermissions(categories);
      if (_disposed || gen != _generation) return;
      _snapshot = next;
      _loaded = true;
    } finally {
      if (!_disposed && gen == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> openNativePermissions() => _repository.openNativePermissions();

  Future<void> disconnect() async {
    if (_disposed || _busy) return;
    final gen = ++_generation;
    _busy = true;
    notifyListeners();
    try {
      final next = await _repository.disconnect();
      if (_disposed || gen != _generation) return;
      _snapshot = next;
      _rangeMetrics = const HealthRangeMetrics();
      _loaded = true;
    } finally {
      if (!_disposed && gen == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadRangeMetrics({
    required DateTime start,
    required DateTime end,
  }) async {
    if (_disposed) return;
    if (!isConnected) {
      if (_rangeMetrics.hasAnyData) {
        _rangeMetrics = const HealthRangeMetrics();
        notifyListeners();
      }
      return;
    }
    final gen = ++_generation;
    try {
      final metrics = await _repository.readRangeMetrics(
        start: start,
        end: end,
      );
      if (_disposed || gen != _generation) return;
      _rangeMetrics = metrics;
      notifyListeners();
    } catch (_) {
      if (_disposed || gen != _generation) return;
      _rangeMetrics = const HealthRangeMetrics();
      notifyListeners();
    }
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _busy = false;
    _rangeMetrics = const HealthRangeMetrics();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
