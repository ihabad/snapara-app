import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/billing_repository.dart';
import '../domain/billing_plan.dart';

final class BillingController extends ChangeNotifier {
  BillingController(
    this._repository, {
    this.onAccountVerifiedRefresh,
  }) {
    if (_repository case final BillingPendingMonitor monitor) {
      monitor.startMonitoring(
        onVerifiedEntitlement: () {
          if (!_disposed && onAccountVerifiedRefresh != null) {
            unawaited(onAccountVerifiedRefresh!());
          }
        },
      );
    }
  }

  final BillingRepository _repository;
  final Future<void> Function()? onAccountVerifiedRefresh;

  BillingPeriod _selectedPeriod = BillingPeriod.annual;
  bool _busy = false;
  BillingOperationResult? _lastResult;
  BillingDisplayPrices _storePrices = const BillingDisplayPrices();
  bool _pricesLoaded = false;
  int _generation = 0;
  bool _disposed = false;

  BillingPeriod get selectedPeriod => _selectedPeriod;
  bool get busy => _busy;
  BillingOperationResult? get lastResult => _lastResult;
  BillingDisplayPrices get storePrices => _storePrices;

  Future<void> loadStorePrices() async {
    if (_disposed || _pricesLoaded) return;
    if (_repository case final BillingCatalogLookup lookup) {
      try {
        final fetched = await lookup.fetchStorePrices();
        if (_disposed) return;
        _pricesLoaded = true;
        if (fetched.monthlyPrice != _storePrices.monthlyPrice ||
            fetched.annualPrice != _storePrices.annualPrice) {
          _storePrices = fetched;
          notifyListeners();
        }
      } catch (_) {
        _pricesLoaded = true;
      }
      return;
    }
    _pricesLoaded = true;
  }

  void selectPeriod(BillingPeriod period) {
    if (_disposed || _selectedPeriod == period) return;
    _selectedPeriod = period;
    notifyListeners();
  }

  Future<BillingOperationResult> purchaseSelectedPlan() =>
      _run(() => _repository.selectPlan(period: _selectedPeriod));

  Future<BillingOperationResult> restorePurchases() =>
      _run(_repository.restorePurchases);

  void clearResult() {
    if (_disposed || _lastResult == null) return;
    _lastResult = null;
    notifyListeners();
  }

  Future<BillingOperationResult> _run(
    Future<BillingOperationResult> Function() op,
  ) async {
    if (_disposed || _busy) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    }
    final generation = ++_generation;
    _busy = true;
    _lastResult = null;
    notifyListeners();

    try {
      final result = await op();
      if (_disposed || generation != _generation) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
        );
      }
      _lastResult = result;
      if (result.status == BillingOutcomeStatus.updated &&
          onAccountVerifiedRefresh != null) {
        await onAccountVerifiedRefresh!();
      }
      return result;
    } catch (_) {
      const fallback = BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
      if (!_disposed && generation == _generation) {
        _lastResult = fallback;
      }
      return fallback;
    } finally {
      if (!_disposed && generation == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    if (_repository case final BillingPendingMonitor monitor) {
      unawaited(monitor.disposeMonitor());
    }
    super.dispose();
  }
}
