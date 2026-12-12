import '../../authentication/domain/account_boundary.dart';

enum BillingPeriod {
  monthly('monthly'),
  annual('annual');

  const BillingPeriod(this.storageKey);
  final String storageKey;
}

enum BillingOutcomeStatus {
  updated,
  pendingConfirmation,
  restoredNoActivePlan,
  pendingStoreDeployment,
  unavailable,
}

final class BillingOperationResult {
  const BillingOperationResult({
    required this.status,
    this.verifiedPlan,
  });

  final BillingOutcomeStatus status;
  final PlanTier? verifiedPlan;
}
