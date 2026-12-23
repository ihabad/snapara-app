import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../billing/presentation/billing_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../private_storage/data/android_private_vault.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../domain/snapara_showcase_contracts.dart';

/// Concrete adapter bridging [AuthenticationController] to [SnaparaAuthGateway].
class AuthenticationControllerAdapter implements SnaparaAuthGateway {
  const AuthenticationControllerAdapter(this.auth);

  final AuthenticationController auth;

  @override
  Future<SnaparaAuthSession?> readSession() async {
    final uid = auth.uid;
    if (uid == null && auth.stage == AuthenticationStage.signedOut) {
      return null;
    }
    return SnaparaAuthSession(
      uid: uid ?? '',
      emailVerified: auth.stage == AuthenticationStage.verified,
      isOnline: auth.stage != AuthenticationStage.unavailable,
    );
  }

  @override
  Future<bool> reauthenticateForDeletion() async =>
      auth.stage == AuthenticationStage.verified;
}

/// Concrete adapter bridging [PreferencesController] and
/// [AndroidPrivateVaultGateway] to [SnaparaVaultLockGateway].
class VaultLockControllerAdapter implements SnaparaVaultLockGateway {
  VaultLockControllerAdapter({
    required this.preferences,
    this.checkDeviceLockAvailable,
    this.readLocalMediaCount,
  });

  final PreferencesController preferences;
  final Future<bool> Function()? checkDeviceLockAvailable;
  final int Function()? readLocalMediaCount;

  Future<bool> _hasDeviceLock() async {
    if (checkDeviceLockAvailable != null) {
      return checkDeviceLockAvailable!();
    }
    final facts = await AndroidPrivateVaultGateway().readDevicePrivacyFacts();
    if (facts == null) return false;
    return facts.credentialConfigured || facts.biometricOrCredentialAvailable;
  }

  @override
  Future<SnaparaVaultState> readVaultState() async {
    final available = await _hasDeviceLock();
    return SnaparaVaultState(
      lockOnOpenEnabled: preferences.lockVaultOnAppOpen,
      deviceLockAvailable: available,
      localMediaCount: readLocalMediaCount?.call() ?? 0,
    );
  }

  @override
  Future<bool> setLockOnOpen(bool enabled) async {
    if (enabled && !(await _hasDeviceLock())) {
      return false;
    }
    await preferences.setLockVaultOnAppOpen(enabled);
    return true;
  }
}

/// Concrete adapter bridging [JourneyController] and [LifestyleController]
/// to [SnaparaProgressNutritionRepository].
class ProgressNutritionControllerAdapter
    implements SnaparaProgressNutritionRepository {
  const ProgressNutritionControllerAdapter({
    this.journeys,
    this.lifestyle,
  });

  final JourneyController? journeys;
  final LifestyleController? lifestyle;

  @override
  Future<SnaparaCheckInSummary> loadSummary() async {
    final dayData = lifestyle?.dayData;
    final nutrition = dayData?.nutrition ?? const [];
    final habits = dayData?.habits ?? const [];
    final kcal = nutrition.fold<int>(0, (sum, e) => sum + (e.calories ?? 0));
    final journeyCount = journeys?.activeJourney == null ? 0 : 1;

    return SnaparaCheckInSummary(
      totalCheckIns: journeyCount,
      mealsLoggedToday: nutrition.length,
      estimatedDailyKcal: kcal,
      habitStreakDays: habits.length,
    );
  }
}

/// Concrete adapter bridging [BillingController] and [AccountBoundaryController]
/// to [SnaparaBillingGateway].
class BillingControllerAdapter implements SnaparaBillingGateway {
  const BillingControllerAdapter({
    required this.accountBoundary,
    this.billing,
  });

  final AccountBoundaryController accountBoundary;
  final BillingController? billing;

  @override
  Future<SnaparaBillingStatus> readBillingStatus() async {
    final isPro = accountBoundary.summary?.plan.isPaid ?? false;
    return SnaparaBillingStatus(
      isPro: isPro,
      inGracePeriod: false,
      planLabel: isPro ? 'Snapara Pro' : 'Free',
    );
  }

  @override
  Future<SnaparaBillingStatus> restorePurchases() async {
    if (billing != null) {
      await billing!.restorePurchases();
    }
    return readBillingStatus();
  }
}
