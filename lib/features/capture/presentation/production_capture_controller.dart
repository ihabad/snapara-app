import 'package:flutter/foundation.dart';

import '../../private_storage/domain/private_storage.dart';
import '../data/vault_capture_repository.dart';
import '../domain/capture_media.dart';

final class ProductionCaptureController extends ChangeNotifier {
  ProductionCaptureController(
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int pageSize = 16;
  static const int maxCachedThumbnails = 48;

  final ProductionCaptureRepository _repository;
  final DateTime Function() _clock;
  int _generation = 0;
  bool _disposed = false;
  bool _loadingArchive = false;
  bool _loadingTrash = false;
  bool _mutating = false;
  bool _hasMore = true;
  StorageFailure? _error;
  String? _journeyId;
  CapturePose? _poseFilter;

  final List<CapturedPhoto> _captures = [];
  final List<TrashedPhoto> _trash = [];
  final Map<String, Uint8List> _thumbnails = {};
  final Map<String, Future<Uint8List?>> _pendingThumbLoads = {};
  final List<String> _compareIds = [];

  ProductionCaptureRepository get repository => _repository;
  bool get loadingArchive => _loadingArchive;
  bool get loadingTrash => _loadingTrash;
  bool get hasMore => _hasMore;
  StorageFailure? get error => _error;
  CapturePose? get poseFilter => _poseFilter;
  List<CapturedPhoto> get captures => List.unmodifiable(_captures);
  List<TrashedPhoto> get trashed => List.unmodifiable(_trash);
  List<String> get compareIds => List.unmodifiable(_compareIds);

  Uint8List? cachedThumbnail(String id) => _thumbnails[id];

  CapturedPhoto? latestForPose(CapturePose pose) {
    for (final item in _captures) {
      if (item.pose == pose) return item;
    }
    return null;
  }

  void toggleCompareSelection(String photoId) {
    if (_disposed) return;
    if (_compareIds.contains(photoId)) {
      _compareIds.remove(photoId);
    } else if (_compareIds.length < 4) {
      _compareIds.add(photoId);
    }
    notifyListeners();
  }

  void clearCompareSelection() {
    if (_disposed || _compareIds.isEmpty) return;
    _compareIds.clear();
    notifyListeners();
  }

  Future<void> loadForJourney(
    String? journeyId, {
    CapturePose? pose,
    bool reset = true,
  }) async {
    if (_disposed) return;
    if (journeyId == null) {
      clear();
      return;
    }
    if (!reset && (_loadingArchive || !_hasMore)) return;
    _journeyId = journeyId;
    _poseFilter = pose;
    final generation = ++_generation;
    if (reset) {
      _captures.clear();
      _hasMore = true;
    }
    _loadingArchive = true;
    _error = null;
    notifyListeners();

    try {
      final page = await _repository.listCaptures(
        journeyId: journeyId,
        pose: pose,
        offset: _captures.length,
        limit: pageSize,
      );
      if (_disposed || generation != _generation) return;
      _captures.addAll(page);
      _hasMore = page.length == pageSize;
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
    } finally {
      if (!_disposed && generation == _generation) {
        _loadingArchive = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() =>
      loadForJourney(_journeyId, pose: _poseFilter, reset: false);

  Future<Uint8List?> ensureThumbnail(String originalId) {
    final cached = _thumbnails[originalId];
    if (cached != null) return Future.value(cached);
    final inFlight = _pendingThumbLoads[originalId];
    if (inFlight != null) return inFlight;

    final generation = _generation;
    final future = () async {
      try {
        final bytes = await _repository.archiveThumbnail(originalId);
        if (_disposed || generation != _generation) return null;
        if (_thumbnails.length >= maxCachedThumbnails &&
            !_thumbnails.containsKey(originalId)) {
          _thumbnails.remove(_thumbnails.keys.first);
        }
        _thumbnails[originalId] = bytes;
        notifyListeners();
        return bytes;
      } catch (_) {
        return null;
      } finally {
        _pendingThumbLoads.remove(originalId);
      }
    }();
    _pendingThumbLoads[originalId] = future;
    return future;
  }

  Future<Uint8List> readOriginal(String id) => _repository.readOriginal(id);

  Future<void> loadTrash({String? journeyId}) async {
    if (_disposed) return;
    final targetJourney = journeyId ?? _journeyId;
    if (targetJourney == null) {
      _trash.clear();
      notifyListeners();
      return;
    }
    final generation = _generation;
    _loadingTrash = true;
    _error = null;
    notifyListeners();
    try {
      final now = _clock();
      await _repository.purgeExpired(now);
      final items = await _repository.listRecentlyDeleted(
        journeyId: targetJourney,
        now: now,
      );
      if (_disposed || generation != _generation) return;
      _trash
        ..clear()
        ..addAll(items);
    } on StorageException catch (e) {
      if (_disposed || generation != _generation) return;
      _error = e.failure;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _error = StorageFailure.unavailable;
    } finally {
      if (!_disposed && generation == _generation) {
        _loadingTrash = false;
        notifyListeners();
      }
    }
  }

  Future<bool> moveToRecentlyDeleted(String id) => _mutate(
    () => _repository.moveToRecentlyDeleted(id, _clock()),
    refreshTrash: true,
  );

  Future<bool> restoreFromRecentlyDeleted(String id) => _mutate(
    () => _repository.restoreFromRecentlyDeleted(id, _clock()),
    refreshTrash: true,
  );

  Future<bool> permanentlyDelete(String id) => _mutate(() async {
    await _repository.permanentlyDeletePhoto(id);
    _thumbnails.remove(id);
    _compareIds.remove(id);
  }, refreshTrash: true);

  Future<bool> _mutate(
    Future<void> Function() action, {
    bool refreshTrash = false,
  }) async {
    final journeyId = _journeyId;
    if (_disposed || _mutating || journeyId == null) return false;
    _mutating = true;
    final generation = ++_generation;
    _error = null;
    try {
      await action();
      if (_disposed || generation != _generation) return false;
      await loadForJourney(journeyId, pose: _poseFilter, reset: true);
      if (refreshTrash) {
        await loadTrash(journeyId: journeyId);
      }
      return _error == null;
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
    } finally {
      _mutating = false;
    }
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _loadingArchive = false;
    _loadingTrash = false;
    _mutating = false;
    _hasMore = true;
    _error = null;
    _journeyId = null;
    _captures.clear();
    _trash.clear();
    _thumbnails.clear();
    _pendingThumbLoads.clear();
    _compareIds.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _captures.clear();
    _trash.clear();
    _thumbnails.clear();
    _pendingThumbLoads.clear();
    super.dispose();
  }
}
