enum AccountStatus { active, suspended, deletionPending, unprovisioned }

enum PlanTier {
  free,
  pro,
  premiumPlus;

  static const premiumMonthlyPriceUsd = 9.99;
  static const premiumPlusMonthlyPriceUsd = 14.99;
  static const premiumMonthlyCredits = 500;
  static const premiumPlusMonthlyCredits = 1500;

  bool get isPaid => this == PlanTier.pro || this == PlanTier.premiumPlus;
}

enum SignInMethod { emailPassword, google, apple }

enum AuthFailureReason {
  invalidCredentials,
  sessionInvalidated,
  emailInUse,
  weakPassword,
  invalidCode,
  codeExpired,
  tooManyRequests,
  network,
  providerUnavailable,
  unavailable,
}

final class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;

  @override
  String toString() => 'AuthFailure(${reason.name})';
}

final class AccountSummary {
  const AccountSummary({
    required this.uid,
    required this.status,
    required this.plan,
    this.username,
    this.displayName,
    this.validUntil,
    this.verifiedAt,
    this.remoteVerified = false,
  });

  final String uid;
  final AccountStatus status;
  final PlanTier plan;
  final String? username;
  final String? displayName;
  final DateTime? validUntil;
  final DateTime? verifiedAt;
  final bool remoteVerified;
}

enum RemoteAccountDeletionOutcome { deleted, reauthRequired, failed }

abstract interface class AccountBoundaryRepository {
  Future<AccountSummary?> fetchAccount(String uid);
}

abstract interface class RemoteAccountLifecycleGateway {
  Future<String?> fetchObfuscatedAccountId(String uid);

  Future<RemoteAccountDeletionOutcome> deleteRemoteAccount();
}

/// Fail-closed placeholder used until Cloud Firestore account sync is enabled.
/// It grants no elevated status or Pro plan and clearly marks remote sync off.
final class PendingRemoteAccountBoundaryRepository
    implements AccountBoundaryRepository {
  const PendingRemoteAccountBoundaryRepository();

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
    remoteVerified: false,
  );
}
