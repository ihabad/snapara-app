import 'package:flutter/foundation.dart';

import '../domain/account_boundary.dart';

enum AccountBoundaryStage { empty, loading, ready, blocked, unavailable }

final class AccountBoundaryController extends ChangeNotifier {
  AccountBoundaryController(this._repository);

  final AccountBoundaryRepository _repository;
  String? _uid;
  int _generation = 0;
  bool _disposed = false;
  AccountBoundaryStage _stage = AccountBoundaryStage.empty;
  AccountSummary? _summary;

  AccountBoundaryStage get stage => _stage;
  AccountSummary? get summary => _summary;
  bool get allowsProductAccess =>
      _stage == AccountBoundaryStage.ready &&
      _summary?.status == AccountStatus.active;

  Future<void> syncForUser(String? uid) async {
    if (_disposed) return;
    if (uid == null) {
      _uid = null;
      _generation++;
      _summary = null;
      _stage = AccountBoundaryStage.empty;
      notifyListeners();
      return;
    }
    if (uid == _uid &&
        (_stage == AccountBoundaryStage.loading ||
            _stage == AccountBoundaryStage.ready)) {
      return;
    }
    _uid = uid;
    final generation = ++_generation;
    _summary = null;
    _stage = AccountBoundaryStage.loading;
    notifyListeners();

    try {
      final result = await _repository.fetchAccount(uid);
      if (_disposed || generation != _generation || _uid != uid) return;
      if (result == null) {
        _summary = AccountSummary(
          uid: uid,
          status: AccountStatus.unprovisioned,
          plan: PlanTier.free,
        );
        _stage = AccountBoundaryStage.blocked;
      } else if (result.status != AccountStatus.active) {
        _summary = result;
        _stage = AccountBoundaryStage.blocked;
      } else {
        _summary = result;
        _stage = AccountBoundaryStage.ready;
      }
    } catch (_) {
      if (_disposed || generation != _generation || _uid != uid) return;
      _summary = null;
      _stage = AccountBoundaryStage.unavailable;
    }
    notifyListeners();
  }

  Future<void> retry() async {
    final uid = _uid;
    if (uid == null) return;
    _stage = AccountBoundaryStage.empty;
    await syncForUser(uid);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
