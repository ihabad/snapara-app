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
  SubscriptionPlanOption _selectedPlan = SubscriptionPlanOption.premium;
  bool _busy = false;
  bool _loadingHistory = false;
  BillingOperationResult? _lastResult;
  BillingDisplayPrices _storePrices = const BillingDisplayPrices();
  List<BillingHistoryEntry> _history = const [];
  bool _pricesLoaded = false;
  int _generation = 0;
  int _historyGeneration = 0;
  bool _disposed = false;

  BillingPeriod get selectedPeriod => _selectedPeriod;
  SubscriptionPlanOption get selectedPlan => _selectedPlan;
  bool get busy => _busy;
  bool get loadingHistory => _loadingHistory;
  BillingOperationResult? get lastResult => _lastResult;
  BillingDisplayPrices get storePrices => _storePrices;
  List<BillingHistoryEntry> get history => List.unmodifiable(_history);
  List<BillingHistoryEntry> get invoices => List.unmodifiable(
    _history.where((e) => e.receiptNumber != null && e.receiptNumber!.isNotEmpty),
  );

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

  void selectSubscriptionPlanOption(SubscriptionPlanOption plan) {
    if (_disposed || _selectedPlan == plan) return;
    _selectedPlan = plan;
    notifyListeners();
  }

  Future<BillingOperationResult> purchaseSelectedPlan() =>
      _run(() => _repository.selectPlan(period: _selectedPeriod));

  Future<BillingOperationResult> purchasePlanOption(
    SubscriptionPlanOption plan,
  ) => _run(() {
    if (_repository case final SubscriptionPlanCapable capable) {
      return capable.selectSubscriptionPlan(plan);
    }
    return _repository.selectPlan(period: BillingPeriod.monthly);
  });

  Future<BillingOperationResult> openPlatformSubscriptionManagement() =>
      _run(() async {
        if (_repository case final SubscriptionPlanCapable capable) {
          return capable.openPlatformSubscriptionManagement();
        }
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
        );
      });

  Future<void> loadBillingHistory(String? uid) async {
    if (_disposed) return;
    if (uid == null || uid.isEmpty) {
      _history = const [];
      notifyListeners();
      return;
    }
    final gen = ++_historyGeneration;
    _loadingHistory = true;
    notifyListeners();
    try {
      if (_repository case final BillingRecordsCapable records) {
        final entries = await records.fetchBillingHistory(uid);
        if (_disposed || gen != _historyGeneration) return;
        _history = entries;
      } else {
        _history = const [];
      }
    } catch (_) {
      if (_disposed || gen != _historyGeneration) return;
      _history = const [];
    } finally {
      if (!_disposed && gen == _historyGeneration) {
        _loadingHistory = false;
        notifyListeners();
      }
    }
  }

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
