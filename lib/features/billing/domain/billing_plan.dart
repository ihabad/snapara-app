import '../../authentication/domain/account_boundary.dart';

enum BillingPeriod {
  monthly('monthly'),
  annual('annual');

  const BillingPeriod(this.storageKey);
  final String storageKey;
}

/// Canonical Phase 7 subscription plans:
/// - Free: $0
/// - Premium: $9.99/month · 500 monthly credits
/// - Premium Plus: $14.99/month · 1,500 monthly credits
/// No annual plans, free trials, discounts, credit rollover, or expiration.
enum SubscriptionPlanOption {
  free(planTier: PlanTier.free, monthlyPriceUsd: 0.0, monthlyCredits: 0),
  premium(planTier: PlanTier.pro, monthlyPriceUsd: 9.99, monthlyCredits: 500),
  premiumPlus(
    planTier: PlanTier.premiumPlus,
    monthlyPriceUsd: 14.99,
    monthlyCredits: 1500,
  );

  const SubscriptionPlanOption({
    required this.planTier,
    required this.monthlyPriceUsd,
    required this.monthlyCredits,
  });

  final PlanTier planTier;
  final double monthlyPriceUsd;
  final int monthlyCredits;

  static SubscriptionPlanOption fromPlanTier(PlanTier? tier) => switch (tier) {
    PlanTier.pro => SubscriptionPlanOption.premium,
    PlanTier.premiumPlus => SubscriptionPlanOption.premiumPlus,
    _ => SubscriptionPlanOption.free,
  };
}

enum BillingRecordStatus { paid, pending, refunded, failed }

final class BillingHistoryEntry {
  const BillingHistoryEntry({
    required this.id,
    required this.title,
    required this.dateUtc,
    required this.amountDisplay,
    required this.status,
    this.receiptNumber,
    this.platformLabel,
  });

  final String id;
  final String title;
  final DateTime dateUtc;
  final String amountDisplay;
  final BillingRecordStatus status;
  final String? receiptNumber;
  final String? platformLabel;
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
