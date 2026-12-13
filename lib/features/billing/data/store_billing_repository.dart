import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../authentication/domain/account_boundary.dart';
import '../domain/billing_plan.dart';
import 'billing_repository.dart';

abstract interface class StorePurchaseClient {
  Stream<List<PurchaseDetails>> get purchaseStream;

  Future<bool> isAvailable();

  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);

  Future<bool> buySubscription({
    required ProductDetails productDetails,
    required String obfuscatedAccountId,
  });

  Future<void> restorePurchases({String? applicationUserName});

  Future<void> completePurchase(PurchaseDetails purchase);
}

typedef BillingCallableInvoker =
    Future<Map<String, Object?>> Function(
      String name, {
      Map<String, Object?> data,
    });

final class PluginStorePurchaseClient implements StorePurchaseClient {
  PluginStorePurchaseClient([InAppPurchase? iap])
    : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) =>
      _iap.queryProductDetails(identifiers);

  @override
  Future<bool> buySubscription({
    required ProductDetails productDetails,
    required String obfuscatedAccountId,
  }) {
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(
        productDetails: productDetails,
        applicationUserName: obfuscatedAccountId,
      ),
    );
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) =>
      _iap.restorePurchases(applicationUserName: applicationUserName);

  @override
  Future<void> completePurchase(PurchaseDetails purchase) =>
      _iap.completePurchase(purchase);
}

sealed class _ForegroundBillingTask {
  _ForegroundBillingTask({required this.uid});

  final String uid;
}

final class _CheckoutTask extends _ForegroundBillingTask {
  _CheckoutTask({
    required super.uid,
    required this.targetProductId,
    required this.completer,
  });

  final String targetProductId;
  final Completer<BillingOperationResult> completer;
  Timer? pendingTimer;

  void completeIfOpen(BillingOperationResult result) {
    pendingTimer?.cancel();
    if (!completer.isCompleted) {
      completer.complete(result);
    }
  }
}

final class _RestoreTask extends _ForegroundBillingTask {
  _RestoreTask({required super.uid});

  final Map<String, PurchaseDetails> collectedByToken =
      <String, PurchaseDetails>{};
  final Completer<void> drainSignal = Completer<void>();
  bool storeCallCompleted = false;
  Timer? drainTimer;

  void recordBatch(
    List<PurchaseDetails> purchases,
    Set<String> allowedProductIds,
    Duration drainDuration,
  ) {
    for (final purchase in purchases) {
      if (!allowedProductIds.contains(purchase.productID)) continue;
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      final token = purchase.verificationData.serverVerificationData.trim();
      if (token.isEmpty) continue;
      collectedByToken[token] = purchase;
      if (collectedByToken.length >= 10) {
        finishDrain();
        return;
      }
    }
    if (storeCallCompleted) {
      scheduleDrain(drainDuration);
    }
  }

  void markStoreCallCompleted(Duration drainDuration) {
    storeCallCompleted = true;
    if (collectedByToken.length >= 10) {
      finishDrain();
      return;
    }
    scheduleDrain(drainDuration);
  }

  void scheduleDrain(Duration drainDuration) {
    if (drainSignal.isCompleted) return;
    drainTimer?.cancel();
    drainTimer = Timer(drainDuration, finishDrain);
  }

  void finishDrain() {
    drainTimer?.cancel();
    if (!drainSignal.isCompleted) {
      drainSignal.complete();
    }
  }
}

final class StoreBillingRepository
    implements
        BillingRepository,
        BillingCatalogLookup,
        BillingPendingMonitor {
  StoreBillingRepository({
    required this._readCurrentUid,
    required this._fetchObfuscatedAccountId,
    StorePurchaseClient? storeClient,
    this._functions,
    this._callableInvoker,
    String? packageName,
    this._purchasesEnabled = true,
    DateTime Function()? clockUtc,
    this._requestTimeout = const Duration(seconds: 25),
    this._restoreWindow = const Duration(seconds: 6),
    this._postRestoreDrain = const Duration(milliseconds: 250),
    this._pendingSettlementWait = const Duration(milliseconds: 1500),
  }) : _storeClient = storeClient ?? PluginStorePurchaseClient(),
       _packageName = packageName ?? defaultPackageName(),
       _clockUtc = clockUtc ?? (() => DateTime.now().toUtc());

  static const String monthlyProductId = 'snapara_pro_monthly';
  static const String annualProductId = 'snapara_pro_annual';
  static const Set<String> allowedProductIds = {
    monthlyProductId,
    annualProductId,
  };

  static String defaultPackageName() => switch (appFlavor) {
    'local' => 'app.snapara.local',
    'staging' => 'app.snapara.staging',
    _ => 'app.snapara',
  };

  final String? Function() _readCurrentUid;
  final Future<String?> Function(String uid) _fetchObfuscatedAccountId;
  final StorePurchaseClient _storeClient;
  final FirebaseFunctions? _functions;
  final BillingCallableInvoker? _callableInvoker;
  final String _packageName;
  final bool _purchasesEnabled;
  final DateTime Function() _clockUtc;
  final Duration _requestTimeout;
  final Duration _restoreWindow;
  final Duration _postRestoreDrain;
  final Duration _pendingSettlementWait;

  OfflineEntitlementSnapshot? _offlineSnapshot;
  StreamSubscription<List<PurchaseDetails>>? _streamSub;
  Future<void> _streamChain = Future<void>.value();
  _ForegroundBillingTask? _activeTask;
  void Function()? _onVerifiedEntitlement;
  bool _disposedMonitor = false;
  final Set<String> _inFlightTokens = <String>{};
  final Set<String> _settledTokens = <String>{};

  void _recordSettledToken(String uid, String token) {
    final key = '$uid:$token';
    if (_settledTokens.length >= 64 && !_settledTokens.contains(key)) {
      _settledTokens.remove(_settledTokens.first);
    }
    _settledTokens.add(key);
  }

  void _clearSettledToken(String uid, String token) {
    if (token.isEmpty) return;
    _settledTokens.remove('$uid:$token');
  }

  void _ensureStreamSubscribed() {
    if (_disposedMonitor || _streamSub != null) return;
    _streamSub = _storeClient.purchaseStream.listen(
      (purchases) {
        if (_disposedMonitor || !_purchasesEnabled) return;
        _streamChain = _streamChain
            .then((_) => _processStreamBatch(purchases))
            .catchError((Object _) {
              // Errors inside individual deliveries are already mapped to task outcomes.
            });
      },
      onError: (Object error) {
        final task = _activeTask;
        if (task is _CheckoutTask) {
          task.completeIfOpen(
            BillingOperationResult(
              status: BillingOutcomeStatus.unavailable,
              failureReason: _mapStreamError(error),
            ),
          );
        } else if (task is _RestoreTask) {
          task.finishDrain();
        }
      },
    );
  }

  @override
  void startMonitoring({void Function()? onVerifiedEntitlement}) {
    _onVerifiedEntitlement = onVerifiedEntitlement;
    _ensureStreamSubscribed();
  }

  @override
  Future<void> disposeMonitor() async {
    _disposedMonitor = true;
    _onVerifiedEntitlement = null;
    _settledTokens.clear();
    final task = _activeTask;
    _activeTask = null;
    if (task is _CheckoutTask) {
      task.completeIfOpen(
        const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unknown,
        ),
      );
    } else if (task is _RestoreTask) {
      task.finishDrain();
    }
    final sub = _streamSub;
    _streamSub = null;
    await sub?.cancel();
  }

  Future<void> _processStreamBatch(List<PurchaseDetails> purchases) async {
    if (_disposedMonitor || !_purchasesEnabled) return;
    final task = _activeTask;
    if (task is _RestoreTask) {
      task.recordBatch(purchases, allowedProductIds, _postRestoreDrain);
      return;
    }
    if (task is _CheckoutTask) {
      await _handleCheckoutBatch(task, purchases);
      return;
    }
    await _handleBackgroundUpdates(purchases);
  }

  Future<void> _handleCheckoutBatch(
    _CheckoutTask task,
    List<PurchaseDetails> purchases,
  ) async {
    final deferred = <PurchaseDetails>[];
    for (final purchase in purchases) {
      if (_disposedMonitor) return;
      if (purchase.productID != task.targetProductId) {
        deferred.add(purchase);
        continue;
      }
      final token = purchase.verificationData.serverVerificationData.trim();
      if (purchase.status == PurchaseStatus.pending) {
        _clearSettledToken(task.uid, token);
        task.pendingTimer ??= Timer(_pendingSettlementWait, () {
          task.completeIfOpen(
            const BillingOperationResult(
              status: BillingOutcomeStatus.pendingConfirmation,
            ),
          );
        });
        continue;
      }
      if (purchase.status == PurchaseStatus.canceled ||
          purchase.status == PurchaseStatus.error) {
        _clearSettledToken(task.uid, token);
        await _safeCompletePurchase(purchase);
        task.completeIfOpen(
          BillingOperationResult(
            status: BillingOutcomeStatus.unavailable,
            failureReason: purchase.status == PurchaseStatus.canceled
                ? BillingFailureReason.cancelled
                : _mapPurchaseError(purchase.error),
          ),
        );
        continue;
      }
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        if (task.completer.isCompleted) {
          continue;
        }
        if (_readCurrentUid()?.trim() != task.uid) {
          task.completeIfOpen(
            const BillingOperationResult(
              status: BillingOutcomeStatus.unavailable,
              failureReason: BillingFailureReason.unauthenticated,
            ),
          );
          continue;
        }
        if (token.isEmpty) {
          task.completeIfOpen(
            const BillingOperationResult(
              status: BillingOutcomeStatus.unavailable,
              failureReason: BillingFailureReason.storeUnavailable,
            ),
          );
          continue;
        }
        if (_settledTokens.contains('${task.uid}:$token') ||
            !_inFlightTokens.add(token)) {
          continue;
        }
        unawaited(_verifyCheckoutPurchase(task, purchase, token));
      }
    }
    if (deferred.isNotEmpty) {
      await _handleBackgroundUpdates(deferred);
    }
  }

  Future<void> _verifyCheckoutPurchase(
    _CheckoutTask task,
    PurchaseDetails purchase,
    String token,
  ) async {
    try {
      final verified = await _verifySinglePurchase(
        uid: task.uid,
        purchase: purchase,
      );
      if (verified.status == BillingOutcomeStatus.updated) {
        await _safeCompletePurchase(purchase);
        _recordSettledToken(task.uid, token);
      }
      task.completeIfOpen(verified);
      if (task.completer.isCompleted &&
          verified.status == BillingOutcomeStatus.updated &&
          !_disposedMonitor &&
          _activeTask == null) {
        _onVerifiedEntitlement?.call();
      }
    } on Object catch (error) {
      task.completeIfOpen(_mapExceptionToResult(error, restoreFlow: false));
    } finally {
      _inFlightTokens.remove(token);
    }
  }

  Future<void> _handleBackgroundUpdates(List<PurchaseDetails> purchases) async {
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) return;
    for (final purchase in purchases) {
      if (_disposedMonitor || _activeTask != null) return;
      if (!allowedProductIds.contains(purchase.productID)) continue;
      final token = purchase.verificationData.serverVerificationData.trim();
      if (purchase.status == PurchaseStatus.canceled ||
          purchase.status == PurchaseStatus.error) {
        _clearSettledToken(uid, token);
        await _safeCompletePurchase(purchase);
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      if (token.isEmpty ||
          _settledTokens.contains('$uid:$token') ||
          !_inFlightTokens.add(token)) {
        continue;
      }
      unawaited(_verifyBackgroundPurchase(uid, purchase, token));
    }
  }

  Future<void> _verifyBackgroundPurchase(
    String uid,
    PurchaseDetails purchase,
    String token,
  ) async {
    try {
      if (_disposedMonitor || _readCurrentUid()?.trim() != uid) return;
      final res = await _verifySinglePurchase(uid: uid, purchase: purchase);
      if (res.status == BillingOutcomeStatus.updated) {
        await _safeCompletePurchase(purchase);
        _recordSettledToken(uid, token);
        if (!_disposedMonitor) {
          _onVerifiedEntitlement?.call();
        }
      }
    } on FirebaseFunctionsException {
      // Leave pendingCompletePurchase incomplete so store retries safely later.
    } on TimeoutException {
      // Leave pendingCompletePurchase incomplete for retry when online.
    } on PlatformException {
      // Leave pendingCompletePurchase incomplete on transient store error.
    } finally {
      _inFlightTokens.remove(token);
    }
  }

  Future<void> _safeCompletePurchase(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    try {
      await _storeClient.completePurchase(purchase);
    } on PlatformException {
      // Non-fatal; Google Play will re-deliver unacknowledged items if needed.
    } on TimeoutException {
      // Non-fatal; retryable on next stream pass.
    }
  }

  OfflineEntitlementSnapshot? readOfflineSnapshotForUid(String uid) {
    final snapshot = _offlineSnapshot;
    if (snapshot == null) return null;
    return snapshot.uid == uid ? snapshot : null;
  }

  PlanTier resolveOfflinePlan(String uid) {
    final snapshot = _offlineSnapshot;
    if (snapshot == null) return PlanTier.free;
    return snapshot.isEntitledFor(activeUid: uid, nowUtc: _clockUtc())
        ? PlanTier.pro
        : PlanTier.free;
  }

  @override
  Future<BillingDisplayPrices> fetchStorePrices() async {
    try {
      final available = await _storeClient.isAvailable().timeout(
        const Duration(seconds: 8),
      );
      if (!available) return const BillingDisplayPrices();
      final response = await _storeClient
          .queryProductDetails(allowedProductIds)
          .timeout(const Duration(seconds: 10));
      String? monthly;
      String? annual;
      for (final product in response.productDetails) {
        if (product.id == monthlyProductId) monthly = product.price;
        if (product.id == annualProductId) annual = product.price;
      }
      return BillingDisplayPrices(
        monthlyPrice: monthly,
        annualPrice: annual,
      );
    } on TimeoutException {
      return const BillingDisplayPrices();
    } on PlatformException {
      return const BillingDisplayPrices();
    }
  }

  @override
  Future<BillingOperationResult> selectPlan({
    required BillingPeriod period,
  }) async {
    if (!_purchasesEnabled) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.pendingStoreDeployment,
        failureReason: BillingFailureReason.backendUnconfigured,
      );
    }
    if (_disposedMonitor || _activeTask != null) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.unknown,
      );
    }
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.unauthenticated,
      );
    }

    final targetProductId = switch (period) {
      BillingPeriod.monthly => monthlyProductId,
      BillingPeriod.annual => annualProductId,
    };
    final task = _CheckoutTask(
      uid: uid,
      targetProductId: targetProductId,
      completer: Completer<BillingOperationResult>(),
    );
    _activeTask = task;
    _ensureStreamSubscribed();

    try {
      final available = await _storeClient.isAvailable().timeout(_requestTimeout);
      if (!available) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
          failureReason: BillingFailureReason.storeUnavailable,
        );
      }

      final obfuscatedId = await _fetchObfuscatedAccountId(uid);
      if (obfuscatedId == null || obfuscatedId.isEmpty) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.backendUnconfigured,
        );
      }
      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unauthenticated,
        );
      }

      final catalog = await _storeClient
          .queryProductDetails(allowedProductIds)
          .timeout(_requestTimeout);
      ProductDetails? targetProduct;
      for (final item in catalog.productDetails) {
        if (item.id == targetProductId) {
          targetProduct = item;
          break;
        }
      }
      if (targetProduct == null) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
          failureReason: BillingFailureReason.storeUnavailable,
        );
      }

      final started = await _storeClient
          .buySubscription(
            productDetails: targetProduct,
            obfuscatedAccountId: obfuscatedId,
          )
          .timeout(_requestTimeout);
      if (!started) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.storeUnavailable,
        );
      }

      return await task.completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.network,
        ),
      );
    } on Object catch (error) {
      return _mapExceptionToResult(error, restoreFlow: false);
    } finally {
      task.pendingTimer?.cancel();
      if (identical(_activeTask, task)) {
        _activeTask = null;
      }
    }
  }

  @override
  Future<BillingOperationResult> restorePurchases() async {
    if (!_purchasesEnabled) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.pendingStoreDeployment,
        failureReason: BillingFailureReason.backendUnconfigured,
      );
    }
    if (_disposedMonitor || _activeTask != null) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.unknown,
      );
    }
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.unauthenticated,
      );
    }

    final task = _RestoreTask(uid: uid);
    _activeTask = task;
    _ensureStreamSubscribed();

    try {
      final available = await _storeClient.isAvailable().timeout(_requestTimeout);
      if (!available) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
          failureReason: BillingFailureReason.storeUnavailable,
        );
      }

      final obfuscatedId = await _fetchObfuscatedAccountId(uid);
      if (obfuscatedId == null || obfuscatedId.isEmpty) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.backendUnconfigured,
        );
      }
      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unauthenticated,
        );
      }

      await _storeClient
          .restorePurchases(applicationUserName: obfuscatedId)
          .timeout(_requestTimeout);
      await _streamChain;
      task.markStoreCallCompleted(_postRestoreDrain);
      await task.drainSignal.future.timeout(
        _restoreWindow,
        onTimeout: () {
          task.finishDrain();
        },
      );
      await _streamChain;

      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unauthenticated,
        );
      }

      if (task.collectedByToken.isEmpty) {
        _offlineSnapshot = OfflineEntitlementSnapshot(
          uid: uid,
          plan: PlanTier.free,
        );
        return const BillingOperationResult(
          status: BillingOutcomeStatus.restoredNoActivePlan,
          verifiedPlan: PlanTier.free,
        );
      }

      final entries = task.collectedByToken.values.take(10).toList(growable: false);
      final payload = entries
          .map(
            (p) => <String, Object?>{
              'productId': p.productID,
              'purchaseToken': p.verificationData.serverVerificationData.trim(),
              'packageName': _packageName,
            },
          )
          .toList(growable: false);

      final response = await _invokeCallable(
        'restorePlayPurchases',
        data: <String, Object?>{'purchases': payload},
      );
      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unauthenticated,
        );
      }

      final result = _toVerifiedResult(uid, response, restoreFlow: true);
      if (result.status == BillingOutcomeStatus.updated) {
        final verifiedProductId = response['productId'];
        for (final purchase in entries) {
          if (verifiedProductId is String &&
              verifiedProductId.isNotEmpty &&
              purchase.productID != verifiedProductId) {
            continue;
          }
          await _safeCompletePurchase(purchase);
        }
      }
      return result;
    } on Object catch (error) {
      return _mapExceptionToResult(error, restoreFlow: true);
    } finally {
      task.finishDrain();
      if (identical(_activeTask, task)) {
        _activeTask = null;
      }
    }
  }

  Future<BillingOperationResult> _verifySinglePurchase({
    required String uid,
    required PurchaseDetails purchase,
  }) async {
    final token = purchase.verificationData.serverVerificationData.trim();
    if (token.isEmpty || !allowedProductIds.contains(purchase.productID)) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.storeUnavailable,
      );
    }
    final response = await _invokeCallable(
      'verifyPlaySubscription',
      data: <String, Object?>{
        'productId': purchase.productID,
        'purchaseToken': token,
        'packageName': _packageName,
      },
    );
    return _toVerifiedResult(uid, response, restoreFlow: false);
  }

  BillingOperationResult _toVerifiedResult(
    String uid,
    Map<String, Object?> response, {
    required bool restoreFlow,
  }) {
    final rawPlan = response['plan'];
    final rawExpiry = response['validUntilMs'];
    final validUntilUtc = rawExpiry is num
        ? DateTime.fromMillisecondsSinceEpoch(rawExpiry.toInt(), isUtc: true)
        : null;
    final now = _clockUtc();
    final isPro =
        rawPlan == 'pro' &&
        validUntilUtc != null &&
        validUntilUtc.isAfter(now);
    final plan = isPro ? PlanTier.pro : PlanTier.free;

    _offlineSnapshot = OfflineEntitlementSnapshot(
      uid: uid,
      plan: plan,
      validUntilUtc: isPro ? validUntilUtc : null,
      verifiedAtUtc: now,
    );

    if (isPro) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.updated,
        verifiedPlan: PlanTier.pro,
      );
    }
    return BillingOperationResult(
      status: restoreFlow
          ? BillingOutcomeStatus.restoredNoActivePlan
          : BillingOutcomeStatus.unavailable,
      verifiedPlan: PlanTier.free,
    );
  }

  BillingOperationResult _mapExceptionToResult(
    Object error, {
    required bool restoreFlow,
  }) {
    if (error is TimeoutException) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: BillingFailureReason.network,
      );
    }
    if (error is FirebaseFunctionsException) {
      return switch (error.code) {
        'failed-precondition' => const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
          failureReason: BillingFailureReason.backendUnconfigured,
        ),
        'permission-denied' => BillingOperationResult(
          status: restoreFlow
              ? BillingOutcomeStatus.restoredNoActivePlan
              : BillingOutcomeStatus.unavailable,
          verifiedPlan: restoreFlow ? PlanTier.free : null,
          failureReason: BillingFailureReason.accountMismatch,
        ),
        'unauthenticated' => const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unauthenticated,
        ),
        'unavailable' || 'deadline-exceeded' => const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.network,
        ),
        _ => const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
          failureReason: BillingFailureReason.unknown,
        ),
      };
    }
    if (error is PlatformException) {
      return BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
        failureReason: _mapPlatformException(error),
      );
    }
    return const BillingOperationResult(
      status: BillingOutcomeStatus.unavailable,
      failureReason: BillingFailureReason.unknown,
    );
  }

  BillingFailureReason _mapPlatformException(PlatformException error) {
    final code = error.code.toLowerCase();
    if (code.contains('cancel')) return BillingFailureReason.cancelled;
    if (code.contains('network') || code.contains('timeout')) {
      return BillingFailureReason.network;
    }
    if (code.contains('unauth')) return BillingFailureReason.unauthenticated;
    return BillingFailureReason.storeUnavailable;
  }

  BillingFailureReason _mapPurchaseError(IAPError? error) {
    if (error == null) return BillingFailureReason.storeUnavailable;
    final text = '${error.code} ${error.message}'.toLowerCase();
    if (text.contains('cancel')) return BillingFailureReason.cancelled;
    if (text.contains('network') ||
        text.contains('timeout') ||
        text.contains('service_disconnected')) {
      return BillingFailureReason.network;
    }
    return BillingFailureReason.storeUnavailable;
  }

  BillingFailureReason _mapStreamError(Object error) {
    if (error is TimeoutException) return BillingFailureReason.network;
    if (error is PlatformException) return _mapPlatformException(error);
    return BillingFailureReason.storeUnavailable;
  }

  Future<Map<String, Object?>> _invokeCallable(
    String name, {
    Map<String, Object?> data = const <String, Object?>{},
  }) async {
    if (_callableInvoker != null) {
      return _callableInvoker(name, data: data);
    }
    final functions = _functions ?? FirebaseFunctions.instance;
    final callable = functions.httpsCallable(
      name,
      options: HttpsCallableOptions(timeout: _requestTimeout),
    );
    final response = await callable.call<Object?>(data).timeout(_requestTimeout);
    final raw = response.data;
    if (raw is Map<Object?, Object?>) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return const <String, Object?>{};
  }
}
