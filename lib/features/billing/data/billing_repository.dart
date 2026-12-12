import '../domain/billing_plan.dart';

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
