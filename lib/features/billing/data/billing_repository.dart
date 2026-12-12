import '../../authentication/domain/account_boundary.dart';
import '../domain/billing_plan.dart';

final class BillingDisplayPrices {
  const BillingDisplayPrices({this.monthlyPrice, this.annualPrice});

  final String? monthlyPrice;
  final String? annualPrice;
}

final class OfflineEntitlementSnapshot {
  const OfflineEntitlementSnapshot({
    required this.uid,
    required this.plan,
    this.validUntilUtc,
  });

  final String uid;
  final PlanTier plan;
  final DateTime? validUntilUtc;

  bool isEntitledFor({
    required String activeUid,
    required DateTime nowUtc,
  }) =>
      uid == activeUid &&
      plan == PlanTier.pro &&
      validUntilUtc != null &&
      validUntilUtc!.isAfter(nowUtc);
}

abstract interface class BillingCatalogLookup {
  Future<BillingDisplayPrices> fetchStorePrices();
}

/// Contract for store billing and purchase restoration.
/// Pro entitlements must be granted only via trusted backend/store verification.
abstract interface class BillingRepository {
  Future<BillingOperationResult> selectPlan({required BillingPeriod period});

  Future<BillingOperationResult> restorePurchases();
}

/// Fail-closed default until Google Play Billing / Apple StoreKit and server
/// receipt validation are deployed and configured.
final class PendingBillingRepository implements BillingRepository {
  const PendingBillingRepository();

  @override
  Future<BillingOperationResult> selectPlan({
    required BillingPeriod period,
  }) async => const BillingOperationResult(
    status: BillingOutcomeStatus.pendingStoreDeployment,
  );

  @override
  Future<BillingOperationResult> restorePurchases() async =>
      const BillingOperationResult(
        status: BillingOutcomeStatus.pendingStoreDeployment,
      );
}
