import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/billing/data/billing_repository.dart';
import 'package:snapara_app/features/billing/domain/billing_plan.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/health/domain/health_sync.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/videos/domain/transformation_video.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Phase 7 Domain & Fail-Closed Billing/Credits Contracts', () {
    test(
      'SubscriptionPlanOption enforces exact Free/Premium/Premium Plus pricing & credits with zero annual/discount/trial claims',
      () {
        expect(SubscriptionPlanOption.free.monthlyPriceUsd, 0.0);
        expect(SubscriptionPlanOption.free.monthlyCredits, 0);
        expect(SubscriptionPlanOption.premium.monthlyPriceUsd, 9.99);
        expect(SubscriptionPlanOption.premium.monthlyCredits, 500);
        expect(SubscriptionPlanOption.premiumPlus.monthlyPriceUsd, 14.99);
        expect(SubscriptionPlanOption.premiumPlus.monthlyCredits, 1500);
        expect(PlanTier.pro.isPaid, isTrue);
        expect(PlanTier.premiumPlus.isPaid, isTrue);
        expect(PlanTier.free.isPaid, isFalse);
      },
    );

    test(
      'PendingBillingRepository & PendingRemoteCreditsRepository fail closed with empty histories and pendingStoreDeployment',
      () async {
        const billing = PendingBillingRepository();
        expect(
          (await billing.selectSubscriptionPlan(SubscriptionPlanOption.premium))
              .status,
          BillingOutcomeStatus.pendingStoreDeployment,
        );
        expect(
          (await billing.openPlatformSubscriptionManagement()).status,
          BillingOutcomeStatus.pendingStoreDeployment,
        );
        expect(await billing.fetchBillingHistory('uid-1'), isEmpty);

        const credits = PendingRemoteCreditsRepository();
        expect((await credits.fetchBalance('uid-1')).credits, 0);
        expect(await credits.fetchCreditHistory('uid-1'), isEmpty);
      },
    );
  });

  testWidgets(
    'Screens 54-62 & 77-78: Grouped Settings Hub, Appearance, Metric/Imperial Units, 7-Toggle Reminders, Account & Security, Privacy Center, Storage & Data, Delete Account & Sign Out Confirmation',
    (tester) async {
      final auth = _Phase7AuthFake();
      final vault = _Phase7VaultGateway();
      final prefs = LocalMemoryPreferencesRepository();
      final studio = _Phase7StudioRepo();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _Phase7BoundaryFake(plan: PlanTier.free),
          preferences: prefs,
          vaultGateway: vault,
          healthSyncRepository: const _Phase7HealthRepo(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-p7');
      await tester.pumpAndSettle();

      // Home has zero credit balances or pricing noise.
      expect(find.textContaining('500 Credits'), findsNothing);
      expect(find.textContaining('\$9.99'), findsNothing);

      // Open Settings from Home top-right icon (Screen 54 / Settings 01).
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('PREFERENCES'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('SUBSCRIPTION & BILLING'), findsOneWidget);
      expect(find.text('SUPPORT'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Measurement Units'), findsOneWidget);
      expect(find.text('Reminders & Notifications'), findsOneWidget);
      expect(find.text('Account & Security'), findsOneWidget);
      expect(find.text('Privacy Center'), findsOneWidget);
      expect(find.text('Connected Health Apps'), findsOneWidget);
      expect(find.text('Storage & Data'), findsOneWidget);

      // Screen 56: Appearance (Light / Dark / System).
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).themeMode, ThemeMode.light);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 57: Measurement Units (Metric vs Imperial, non-destructive note).
      await tester.tap(find.text('Measurement Units'));
      await tester.pumpAndSettle();
      expect(find.text('kg, cm, km, L'), findsOneWidget);
      expect(find.text('lb, ft/in, mi, fl oz'), findsOneWidget);
      expect(
        find.textContaining('never alters your underlying recorded vault data'),
        findsOneWidget,
      );
      await tester.tap(find.text('Imperial'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).measurementSystem, MeasurementSystem.imperial);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 58: Reminders & Notifications (all 7 reminder categories).
      await tester.tap(find.text('Reminders & Notifications'));
      await tester.pumpAndSettle();
      for (final label in const [
        'Daily Check-In',
        'Progress Photo Reminders',
        'Daily Habit Reminders',
        'Nutrition Reminders',
        'Water Intake Reminders',
        'Weekly Progress',
        'Monthly Recap Alerts',
      ]) {
        await tester.ensureVisible(find.text(label));
        expect(find.text(label), findsOneWidget);
      }
      await tester.ensureVisible(find.text('Water Intake Reminders'));
      await tester.tap(find.text('Water Intake Reminders'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Settings'));
      await tester.tap(find.text('Save Settings'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).waterReminderEnabled, isTrue);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 59: Account & Security (Name, Email, edit Name, Email/Google/Apple only — zero Facebook).
      await tester.ensureVisible(find.text('Account & Security'));
      await tester.tap(find.text('Account & Security'));
      await tester.pumpAndSettle();
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Connected Sign-In Method'), findsOneWidget);
      expect(find.textContaining('Facebook'), findsNothing);
      await tester.tap(find.text('Edit Name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Jordan');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Jordan'), findsOneWidget);
      // Let SnackBar dismiss cleanly before tapping Delete Account below it.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Screen 77: Delete Account page (4 explicit impact disclosures + checkbox gate).
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      expect(find.text('Account & Sign-In Data'), findsOneWidget);
      expect(find.text('Local Vault & Backups'), findsOneWidget);
      expect(find.text('Data Retention'), findsOneWidget);
      expect(find.text('Store Subscriptions'), findsOneWidget);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 60: Privacy Center (permissions + external AI consent + local encryption + Privacy Policy).
      await tester.ensureVisible(find.text('Privacy Center'));
      await tester.tap(find.text('Privacy Center'));
      await tester.pumpAndSettle();
      expect(find.text('Device Permissions & Consents'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Photo Library'), findsOneWidget);
      expect(find.text('Microphone'), findsOneWidget);
      expect(find.text('Health Data'), findsOneWidget);
      expect(find.text('External AI Processing'), findsOneWidget);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 62: Storage & Data (Clear Cache preserving photos/videos + Photo Deletion distinction).
      await tester.ensureVisible(find.text('Storage & Data'));
      await tester.tap(find.text('Storage & Data'));
      await tester.pumpAndSettle();
      expect(find.text('Export My Data'), findsOneWidget);
      await tester.ensureVisible(find.text('Photo Deletion'));
      expect(find.text('Photo Deletion'), findsOneWidget);
      expect(
        find.textContaining('Removing a photo from a transformation video timeline keeps the original photo safe'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 78: Sign Out Confirmation Dialog keeps local photos/videos intact and returns to Welcome.
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out of Snapara?'), findsOneWidget);
      expect(
        find.textContaining('stay on this device and are not deleted'),
        findsOneWidget,
      );
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(find.text('Your life. Your progress. Your story.'), findsOneWidget);
      expect(studio.eraseVaultCalls, 0);
    },
  );

  testWidgets(
    'Screens 63-76: Subscription Plans (\$0/\$9.99/\$14.99, zero annual/trial), Credits Wallet (\$1.99 pack & confirmation), Billing History, Invoices, Restore (no duplicate credits) & Help/Legal Terms/Privacy across 10 LTR locales',
    (tester) async {
      final auth = _Phase7AuthFake();
      final vault = _Phase7VaultGateway();
      final billing = _Phase7BillingFake();
      final credits = _Phase7CreditsFake();
      final studio = _Phase7StudioRepo();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _Phase7BoundaryFake(plan: PlanTier.premiumPlus),
          billing: billing,
          creditsRepository: credits,
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: vault,
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-p7-bill');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Premium Plus'), findsOneWidget);

      // Screens 63-66: My Subscription (Free $0, Premium $9.99/month · 500, Premium Plus $14.99/month · 1,500; zero annual/trial/discount).
      await tester.ensureVisible(find.text('My Subscription'));
      await tester.tap(find.text('My Subscription'));
      await tester.pumpAndSettle();
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('\$0'), findsOneWidget);
      expect(find.text('Premium'), findsOneWidget);
      expect(find.text('\$9.99/month'), findsOneWidget);
      expect(find.text('500 monthly credits'), findsOneWidget);
      expect(find.text('Premium Plus'), findsOneWidget);
      expect(find.text('\$14.99/month'), findsOneWidget);
      expect(find.text('1,500 monthly credits'), findsOneWidget);
      expect(find.textContaining('39.99'), findsNothing);
      expect(find.textContaining('Save'), findsNothing);
      expect(find.textContaining('trial'), findsNothing);

      // Manage / Change / Cancel sheets open cleanly.
      await tester.ensureVisible(find.text('Cancel Subscription'));
      await tester.tap(find.text('Cancel Subscription'));
      await tester.pumpAndSettle();
      expect(find.textContaining('platform store subscription settings'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screens 67-69: Credits Wallet (500 Credits for $1.99, confirmation only after confirmed billing).
      await tester.ensureVisible(find.text('Credits'));
      await tester.tap(find.text('Credits'));
      await tester.pumpAndSettle();
      expect(find.text('Available Credits'), findsOneWidget);
      expect(find.text('Each transformation video uses 500 Credits.'), findsOneWidget);
      expect(find.text('500 Credits for \$1.99'), findsOneWidget);

      // First try cancelled -> no Purchase Confirmed shown.
      credits.nextStatus = CreditPackPurchaseStatus.cancelled;
      await tester.tap(find.text('Buy 500 Credits · \$1.99'));
      await tester.pumpAndSettle();
      expect(find.text('Purchase Confirmed'), findsNothing);
      expect(find.text('Purchase cancelled. No charge was made.'), findsOneWidget);

      // Confirmed purchase -> shows Purchase Confirmed & updates balance to 500 Credits.
      credits.nextStatus = CreditPackPurchaseStatus.purchased;
      await tester.tap(find.text('Buy 500 Credits · \$1.99'));
      await tester.pumpAndSettle();
      expect(find.text('Purchase Confirmed'), findsOneWidget);
      expect(find.text('500 Credits'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screens 70-71: Billing & Payment History.
      await tester.ensureVisible(find.text('Billing & Payment History'));
      await tester.tap(find.text('Billing & Payment History'));
      await tester.pumpAndSettle();
      expect(find.text('Manage Platform Billing'), findsOneWidget);
      expect(find.textContaining('Premium Plus'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 72: Invoices & Receipts.
      await tester.ensureVisible(find.text('Invoices & Receipts'));
      await tester.tap(find.text('Invoices & Receipts'));
      await tester.pumpAndSettle();
      expect(find.textContaining('INV-2026-001'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screen 73: Restore Purchases (never duplicates credits).
      await tester.ensureVisible(find.text('Restore Purchases'));
      await tester.tap(find.text('Restore Purchases'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('never duplicates previously granted credits'),
        findsOneWidget,
      );
      await tester.tap(find.text('Restore Purchases').last);
      await tester.pumpAndSettle();
      expect(billing.restoreCount, 1);
      expect(credits.balanceCredits, 500);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Screens 74-76: Help & Legal -> Terms of Service & Privacy Policy.
      await tester.ensureVisible(find.text('Help & Legal'));
      await tester.tap(find.text('Help & Legal'));
      await tester.pumpAndSettle();
      expect(find.text('support@snapara.app'), findsOneWidget);
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      await tester.ensureVisible(find.text('Terms of Service'));
      await tester.tap(find.text('Terms of Service'));
      await tester.pumpAndSettle();
      expect(find.textContaining('\$14.99/month'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Privacy Policy'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.textContaining('.snaparabak'), findsWidgets);

      // Verify all 10 LTR locales load every Phase 7 key cleanly (no Arabic).
      expect(AppPreferences.supportedLocales.length, 10);
      expect(
        AppPreferences.supportedLocales.any((l) => l.languageCode == 'ar'),
        isFalse,
      );
      for (final locale in AppPreferences.supportedLocales) {
        final s = await AppLocalizations.delegate.load(locale);
        expect(s.settingsSectionPreferences, isNotEmpty);
        expect(s.settingsSectionSubscriptionBilling, isNotEmpty);
        expect(s.planPremiumPlusCreditsBadge, isNotEmpty);
        expect(s.creditsExtraPackSubtitle, isNotEmpty);
        expect(s.signOutConfirmBody, isNotEmpty);
        expect(s.legalTermsIntro, isNotEmpty);
        expect(s.legalPrivacyLocalFirst, isNotEmpty);
      }
    },
  );
}

final class _Phase7AuthFake
    implements AuthenticationRepository, DisplayNameReadable, AccountProfileCapable {
  final _ctrl = StreamController<String?>.broadcast();
  String? _uid;
  String? _name = 'Alex';

  void emit(String? uid) {
    _uid = uid;
    _ctrl.add(uid);
  }

  Future<void> close() => _ctrl.close();

  @override
  Stream<String?> get accountChanges => _ctrl.stream;
  @override
  String? get currentEmail => _uid == null ? null : 'alex@snapara.app';
  @override
  String? get currentDisplayName => _name;
  @override
  SignInMethod get connectedSignInMethod => SignInMethod.emailPassword;
  @override
  Future<void> updateDisplayName(String name) async => _name = name;
  @override
  Future<void> requestEmailChange(String newEmail) async {}
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
  @override
  Future<bool> checkEmailVerification(String uid) async => true;
  @override
  Future<void> register(String e, String p, {String? displayName}) async {}
  @override
  Future<void> sendPasswordReset(String e) async {}
  @override
  Future<void> sendVerification() async {}
  @override
  Future<void> signIn(String e, String p) async {}
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async => emit(null);
}

final class _Phase7BoundaryFake implements AccountBoundaryRepository {
  const _Phase7BoundaryFake({required this.plan});
  final PlanTier plan;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: plan,
    remoteVerified: true,
  );
}

final class _Phase7BillingFake
    implements
        BillingRepository,
        SubscriptionPlanCapable,
        BillingRecordsCapable {
  int restoreCount = 0;

  @override
  Future<BillingOperationResult> selectPlan({
    required BillingPeriod period,
  }) async => const BillingOperationResult(
    status: BillingOutcomeStatus.pendingStoreDeployment,
  );

  @override
  Future<BillingOperationResult> selectSubscriptionPlan(
    SubscriptionPlanOption plan,
  ) async => const BillingOperationResult(
    status: BillingOutcomeStatus.pendingStoreDeployment,
  );

  @override
  Future<BillingOperationResult> openPlatformSubscriptionManagement() async =>
      const BillingOperationResult(
        status: BillingOutcomeStatus.pendingStoreDeployment,
      );

  @override
  Future<BillingOperationResult> restorePurchases() async {
    restoreCount++;
    return const BillingOperationResult(
      status: BillingOutcomeStatus.restoredNoActivePlan,
    );
  }

  @override
  Future<List<BillingHistoryEntry>> fetchBillingHistory(String uid) async => [
    BillingHistoryEntry(
      id: 'tx-1',
      title: 'Premium Plus',
      dateUtc: DateTime.utc(2026, 6, 1),
      amountDisplay: '\$14.99',
      status: BillingRecordStatus.paid,
      receiptNumber: 'INV-2026-001',
    ),
  ];
}

final class _Phase7CreditsFake
    implements CreditsRepository, CreditHistoryCapable {
  int balanceCredits = 0;
  CreditPackPurchaseStatus nextStatus =
      CreditPackPurchaseStatus.pendingStoreDeployment;

  @override
  Future<CreditsBalance> fetchBalance(String uid) async =>
      CreditsBalance(credits: balanceCredits, remoteVerified: true);

  @override
  Future<List<CreditHistoryEntry>> fetchCreditHistory(String uid) async =>
      const [];

  @override
  Future<CreditReservationResult> reserveForVideo({
    required String uid,
    required String requestId,
    int amount = kTransformationVideoCostCredits,
  }) async => CreditReservationResult(
    outcome: CreditReservationOutcome.insufficientCredits,
    remainingCredits: balanceCredits,
  );

  @override
  Future<void> commitReservation({
    required String uid,
    required String reservationId,
  }) async {}

  @override
  Future<void> refundReservation({
    required String uid,
    required String reservationId,
  }) async {}

  @override
  Future<CreditPackPurchaseResult> purchaseCreditPack500(String uid) async {
    if (nextStatus == CreditPackPurchaseStatus.purchased) {
      balanceCredits += 500;
    }
    return CreditPackPurchaseResult(
      status: nextStatus,
      updatedCredits: balanceCredits,
    );
  }
}

final class _Phase7HealthRepo implements HealthSyncRepository {
  const _Phase7HealthRepo();

  @override
  Future<HealthSyncSnapshot> loadStatus() async => const HealthSyncSnapshot(
    service: HealthPlatformService.appleHealth,
    status: HealthConnectionStatus.disconnected,
    permissions: {},
    platformAvailable: true,
  );

  @override
  Future<HealthSyncSnapshot> connect(Set<HealthDataCategory> categories) =>
      loadStatus();

  @override
  Future<HealthSyncSnapshot> requestPermissions(
    Set<HealthDataCategory> categories,
  ) => loadStatus();

  @override
  Future<HealthSyncSnapshot> disconnect() => loadStatus();

  @override
  Future<bool> openNativePermissions() async => true;

  @override
  Future<HealthRangeMetrics> readRangeMetrics({
    required DateTime start,
    required DateTime end,
  }) async => const HealthRangeMetrics();
}

final class _Phase7VaultGateway
    implements
        PrivateVaultGateway,
        PrivateCatalogGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  final Map<String, OfflineClockSample> _grants = {};

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(hours: 1),
      wallTime: DateTime.utc(2026, 6, 12, 12),
    ),
  );

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async => true;

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async => _grants[account] = sample;

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      _grants[account];

  @override
  Future<void> clearOfflineGrant(String account) async =>
      _grants.remove(account);

  @override
  Future<void> clearAllOfflineGrants() async => _grants.clear();

  @override
  Future<void> open(StorageIdentity identity) async {}
  @override
  Future<void> close() async {}
  @override
  Future<void> setSecureWindow(bool secure) async {}
  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 0,
    photoCount: 0,
    timelineEntryCount: 0,
  );
  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) =>
      throw UnimplementedError();
  @override
  Future<StoredMedia> saveOriginalFile(String path) =>
      throw UnimplementedError();
  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) =>
      throw UnimplementedError();
  @override
  Future<Uint8List> readMedia(String id) => throw UnimplementedError();
  @override
  Future<void> readOriginalToFile(String id, String destinationPath) =>
      throw UnimplementedError();

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    switch (method) {
      case 'loadWorkspaceOverview':
        return <String, Object?>{
          'uid': 'uid-p7',
          'localVaultReady': true,
          'journeyCount': 0,
          'photoCount': 0,
          'timelineEntryCount': 0,
        } as T;
      case 'listJourneys':
      case 'listSleepRange':
      case 'listWeightRecords':
      case 'listMeasurementRecords':
        return <Object?>[] as T;
      default:
        return null;
    }
  }
}

final class _Phase7StudioRepo
    implements StudioRepository, BackupAndDeletionRepository {
  int eraseVaultCalls = 0;

  @override
  Future<StudioRangeSummary> queryRangeSummary({
    required String journeyId,
    required DateTime start,
    required DateTime end,
    CapturePose? pose,
    required bool includeWeight,
  }) => throw UnimplementedError();
  @override
  Future<List<SavedStudioProject>> listSavedProjects(String journeyId) async =>
      const [];
  @override
  Future<SavedStudioProject> upsertSavedProject({
    String? id,
    required String journeyId,
    required StudioProjectKind kind,
    required String title,
    required String configJson,
    required StudioProjectStatus status,
  }) => throw UnimplementedError();
  @override
  Future<void> deleteSavedProject(String id) async {}
  @override
  Future<VaultProfileSettings> readProfileSettings() async =>
      const VaultProfileSettings();
  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async => VaultProfileSettings(
    heightMillimeters: heightMillimeters,
    showBmi: showBmi,
  );
  @override
  Future<GeneratedExportArtifact> renderStudioMp4({
    required List<Map<String, Object?>> frames,
    required String title,
    required StudioStyle style,
    required StudioAspectRatio aspectRatio,
    required int frameDurationMs,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) => throw UnimplementedError();
  @override
  Future<void> cancelRender() async {}
  @override
  Future<GeneratedExportArtifact> generatePdfReport({
    required String title,
    required String rangeLabel,
    required String statsSummary,
    required String disclaimer,
    String? beforePhotoId,
    String? afterPhotoId,
    required String beforeCaption,
    required String afterCaption,
    required List<String> detailLines,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) => throw UnimplementedError();
  @override
  Future<GeneratedExportArtifact> generateShareCard({
    required String title,
    required String beforePhotoId,
    required String afterPhotoId,
    required String beforeLabel,
    required String afterLabel,
    String? summaryLine,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) => throw UnimplementedError();
  @override
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) async {}
  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async => true;
  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async =>
      const StorageDiagnostics(
        originalsBytes: 4096,
        thumbnailsBytes: 1024,
        catalogBytes: 512,
        exportsVideoBytes: 0,
        exportsReportBytes: 0,
        tempBytes: 256,
        availableBytes: 512 * 1024 * 1024,
        exportFiles: [],
      );
  @override
  Future<void> clearExportCache() async {}
  @override
  Future<void> deleteExportFile(String ticket) async {}
  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async => null;
  @override
  Future<String?> pickBackupOpenToken() async => null;
  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async => null;
  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) => throw UnimplementedError();
  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) => throw UnimplementedError();
  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) => throw UnimplementedError();
  @override
  Future<void> eraseLocalVault() async => eraseVaultCalls++;
  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async => const LocalAccountDeletionOutcome(
    status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
    localVaultErased: true,
    backendRecordsErased: false,
  );
}
