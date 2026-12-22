/// Typed domain models and repository/gateway interfaces for wiring the
/// Snapara premium screens to auth, vault lock, check-in/nutrition records,
/// and billing/restore status without coupling UI to platform SDKs.
library;

class SnaparaAuthSession {
  const SnaparaAuthSession({
    required this.uid,
    required this.emailVerified,
    required this.isOnline,
  });

  final String uid;
  final bool emailVerified;
  final bool isOnline;
}

class SnaparaVaultState {
  const SnaparaVaultState({
    required this.lockOnOpenEnabled,
    required this.deviceLockAvailable,
    required this.localMediaCount,
  });

  final bool lockOnOpenEnabled;
  final bool deviceLockAvailable;
  final int localMediaCount;
}

class SnaparaCheckInSummary {
  const SnaparaCheckInSummary({
    required this.totalCheckIns,
    required this.mealsLoggedToday,
    required this.estimatedDailyKcal,
    required this.habitStreakDays,
  });

  final int totalCheckIns;
  final int mealsLoggedToday;
  final int estimatedDailyKcal;
  final int habitStreakDays;
}

class SnaparaBillingStatus {
  const SnaparaBillingStatus({
    required this.isPro,
    required this.inGracePeriod,
    required this.planLabel,
  });

  final bool isPro;
  final bool inGracePeriod;
  final String planLabel;
}

abstract interface class SnaparaAuthGateway {
  Future<SnaparaAuthSession?> readSession();
  Future<bool> reauthenticateForDeletion();
}

abstract interface class SnaparaVaultLockGateway {
  Future<SnaparaVaultState> readVaultState();
  Future<bool> setLockOnOpen(bool enabled);
}

abstract interface class SnaparaProgressNutritionRepository {
  Future<SnaparaCheckInSummary> loadSummary();
}

abstract interface class SnaparaBillingGateway {
  Future<SnaparaBillingStatus> readBillingStatus();
  Future<SnaparaBillingStatus> restorePurchases();
}
