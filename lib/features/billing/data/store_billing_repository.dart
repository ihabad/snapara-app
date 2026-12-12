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
  final Duration _pendingSettlementWait;

  OfflineEntitlementSnapshot? _offlineSnapshot;
  StreamSubscription<List<PurchaseDetails>>? _monitorSub;
  void Function()? _onVerifiedEntitlement;
  bool _disposedMonitor = false;
  int _activeForegroundFlows = 0;
  final Set<String> _inFlightTokens = <String>{};

  @override
  void startMonitoring({void Function()? onVerifiedEntitlement}) {
    _onVerifiedEntitlement = onVerifiedEntitlement;
    if (_disposedMonitor || _monitorSub != null) return;
    _monitorSub = _storeClient.purchaseStream.listen(
      (purchases) {
        if (_activeForegroundFlows > 0 ||
            _disposedMonitor ||
            !_purchasesEnabled) {
          return;
        }
        unawaited(_handleBackgroundUpdates(purchases));
      },
      onError: (_) {},
    );
  }

  @override
  Future<void> disposeMonitor() async {
    _disposedMonitor = true;
    _onVerifiedEntitlement = null;
    final sub = _monitorSub;
    _monitorSub = null;
    await sub?.cancel();
  }

  Future<void> _handleBackgroundUpdates(List<PurchaseDetails> purchases) async {
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) return;
    for (final purchase in purchases) {
      if (_disposedMonitor || _activeForegroundFlows > 0) return;
      if (!allowedProductIds.contains(purchase.productID)) continue;
      if (purchase.status == PurchaseStatus.canceled ||
          purchase.status == PurchaseStatus.error) {
        if (purchase.pendingCompletePurchase) {
          try {
            await _storeClient.completePurchase(purchase);
          } catch (_) {}
        }
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      final token = purchase.verificationData.serverVerificationData.trim();
      if (token.isEmpty || !_inFlightTokens.add(token)) continue;
      try {
        if (_readCurrentUid()?.trim() != uid) continue;
        final res = await _verifySinglePurchase(uid: uid, purchase: purchase);
        if (purchase.pendingCompletePurchase && res.verifiedPlan != null) {
          await _storeClient.completePurchase(purchase);
        }
        if (res.status == BillingOutcomeStatus.updated && !_disposedMonitor) {
          _onVerifiedEntitlement?.call();
        }
      } catch (_) {
        // Leave pendingCompletePurchase incomplete so store retries safely later.
      } finally {
        _inFlightTokens.remove(token);
      }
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
    } catch (_) {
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
      );
    }
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    }

    _activeForegroundFlows++;
    try {
      final available = await _storeClient.isAvailable().timeout(_requestTimeout);
      if (!available) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
        );
      }

      final obfuscatedId = await _fetchObfuscatedAccountId(uid);
      if (obfuscatedId == null || obfuscatedId.isEmpty) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
        );
      }
      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
        );
      }

      final targetProductId = switch (period) {
        BillingPeriod.monthly => monthlyProductId,
        BillingPeriod.annual => annualProductId,
      };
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
        );
      }

      final completer = Completer<BillingOperationResult>();
      Timer? pendingTimer;
      StreamSubscription<List<PurchaseDetails>>? sub;
      sub = _storeClient.purchaseStream.listen(
        (purchases) async {
          for (final purchase in purchases) {
            if (purchase.productID != targetProductId) continue;
            if (purchase.status == PurchaseStatus.pending) {
              pendingTimer ??= Timer(_pendingSettlementWait, () {
                if (!completer.isCompleted) {
                  completer.complete(
                    const BillingOperationResult(
                      status: BillingOutcomeStatus.pendingConfirmation,
                    ),
                  );
                }
              });
              continue;
            }
            pendingTimer?.cancel();
            if (purchase.status == PurchaseStatus.canceled ||
                purchase.status == PurchaseStatus.error) {
              if (purchase.pendingCompletePurchase) {
                try {
                  await _storeClient.completePurchase(purchase);
                } catch (_) {}
              }
              if (!completer.isCompleted) {
                completer.complete(
                  const BillingOperationResult(
                    status: BillingOutcomeStatus.unavailable,
                  ),
                );
              }
              return;
            }

            if (purchase.status == PurchaseStatus.purchased ||
                purchase.status == PurchaseStatus.restored) {
              if (_readCurrentUid()?.trim() != uid) {
                if (!completer.isCompleted) {
                  completer.complete(
                    const BillingOperationResult(
                      status: BillingOutcomeStatus.unavailable,
                    ),
                  );
                }
                return;
              }
              try {
                final verified = await _verifySinglePurchase(
                  uid: uid,
                  purchase: purchase,
                );
                if (purchase.pendingCompletePurchase) {
                  await _storeClient.completePurchase(purchase);
                }
                if (!completer.isCompleted) {
                  completer.complete(verified);
                }
              } catch (_) {
                if (!completer.isCompleted) {
                  completer.complete(
                    const BillingOperationResult(
                      status: BillingOutcomeStatus.unavailable,
                    ),
                  );
                }
              }
              return;
            }
          }
        },
        onError: (_) {
          pendingTimer?.cancel();
          if (!completer.isCompleted) {
            completer.complete(
              const BillingOperationResult(
                status: BillingOutcomeStatus.unavailable,
              ),
            );
          }
        },
      );

      try {
        final started = await _storeClient
            .buySubscription(
              productDetails: targetProduct,
              obfuscatedAccountId: obfuscatedId,
            )
            .timeout(_requestTimeout);
        if (!started) {
          return const BillingOperationResult(
            status: BillingOutcomeStatus.unavailable,
          );
        }
        return await completer.future.timeout(
          const Duration(minutes: 2),
          onTimeout: () => const BillingOperationResult(
            status: BillingOutcomeStatus.unavailable,
          ),
        );
      } finally {
        pendingTimer?.cancel();
        await sub.cancel();
      }
    } catch (_) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    } finally {
      _activeForegroundFlows--;
    }
  }

  @override
  Future<BillingOperationResult> restorePurchases() async {
    if (!_purchasesEnabled) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.pendingStoreDeployment,
      );
    }
    final uid = _readCurrentUid()?.trim();
    if (uid == null || uid.isEmpty) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    }

    _activeForegroundFlows++;
    try {
      final available = await _storeClient.isAvailable().timeout(_requestTimeout);
      if (!available) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.pendingStoreDeployment,
        );
      }
      final obfuscatedId = await _fetchObfuscatedAccountId(uid);
      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
        );
      }

      final collectedByToken = <String, PurchaseDetails>{};
      final doneSignal = Completer<void>();
      late final StreamSubscription<List<PurchaseDetails>> sub;
      Timer? idleTimer;
      void bumpIdle() {
        idleTimer?.cancel();
        idleTimer = Timer(const Duration(milliseconds: 350), () {
          if (!doneSignal.isCompleted) doneSignal.complete();
        });
      }

      sub = _storeClient.purchaseStream.listen(
        (purchases) {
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
              if (!doneSignal.isCompleted) doneSignal.complete();
              return;
            }
          }
          bumpIdle();
        },
        onError: (_) {
          if (!doneSignal.isCompleted) doneSignal.complete();
        },
      );

      try {
        await _storeClient
            .restorePurchases(applicationUserName: obfuscatedId)
            .timeout(_requestTimeout);
        await doneSignal.future.timeout(
          _restoreWindow,
          onTimeout: () {},
        );
      } finally {
        idleTimer?.cancel();
        await sub.cancel();
      }

      if (_readCurrentUid()?.trim() != uid) {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.unavailable,
        );
      }
      if (collectedByToken.isEmpty) {
        _offlineSnapshot = OfflineEntitlementSnapshot(
          uid: uid,
          plan: PlanTier.free,
        );
        return const BillingOperationResult(
          status: BillingOutcomeStatus.restoredNoActivePlan,
          verifiedPlan: PlanTier.free,
        );
      }

      final payload = collectedByToken.values
          .take(10)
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
        );
      }

      for (final purchase in collectedByToken.values) {
        if (purchase.pendingCompletePurchase) {
          try {
            await _storeClient.completePurchase(purchase);
          } catch (_) {}
        }
      }

      return _toVerifiedResult(uid, response, restoreFlow: true);
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'permission-denied') {
        return const BillingOperationResult(
          status: BillingOutcomeStatus.restoredNoActivePlan,
          verifiedPlan: PlanTier.free,
        );
      }
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    } catch (_) {
      return const BillingOperationResult(
        status: BillingOutcomeStatus.unavailable,
      );
    } finally {
      _activeForegroundFlows--;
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
