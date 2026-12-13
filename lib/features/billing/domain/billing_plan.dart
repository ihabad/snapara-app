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

enum BillingFailureReason {
  cancelled,
  network,
  storeUnavailable,
  backendUnconfigured,
  accountMismatch,
  unauthenticated,
  unknown,
}

final class BillingOperationResult {
  const BillingOperationResult({
    required this.status,
    this.verifiedPlan,
    this.failureReason,
  });

  final BillingOutcomeStatus status;
  final PlanTier? verifiedPlan;
  final BillingFailureReason? failureReason;
}
