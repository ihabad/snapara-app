import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/app_router.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/account_boundary_controller.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/billing/data/billing_repository.dart';
import 'package:snapara_app/features/billing/domain/billing_plan.dart';
import 'package:snapara_app/features/billing/presentation/billing_controller.dart';
import 'package:snapara_app/features/premium_showcase/data/snapara_showcase_adapters.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_account_vault_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_onboarding_consent_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_paywall_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_showcase_shell.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_state_views.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/settings/presentation/preferences_controller.dart';
import 'package:snapara_app/features/workspace/data/workspace_repository.dart';
import 'package:snapara_app/features/workspace/domain/workspace_section.dart';
import 'package:snapara_app/features/workspace/presentation/workspace_controller.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

class _FakeAuthRepo implements AuthenticationRepository {
  final _controller = StreamController<String?>.broadcast();

  @override
  Stream<String?> get accountChanges => _controller.stream;

  @override
  String? get currentEmail => 'e2e@snapara.app';

  void emitVerified(String uid) => _controller.add(uid);

  @override
  Future<bool> checkEmailVerification(String uid) async => true;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  void dispose() => _controller.close();
}

class _FakeBoundaryRepo implements AccountBoundaryRepository {
  _FakeBoundaryRepo({this.plan = PlanTier.free});
  PlanTier plan;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    username: 'e2e',
    displayName: 'E2E User',
    status: AccountStatus.active,
    plan: plan,
  );
}

class _FakeWorkspaceRepo implements WorkspaceRepository {
  @override
  Future<WorkspaceOverview> loadOverview(String uid) async => WorkspaceOverview(
    uid: uid,
    localVaultReady: true,
    journeyCount: 1,
    photoCount: 2,
    timelineEntryCount: 3,
  );
}

class _FakePreferencesRepo
    implements PreferencesRepository, OnboardingPreferencesStore {
  AppPreferences _prefs = const AppPreferences();

  @override
  Future<AppPreferences> load() async => _prefs;

  @override
  Future<void> saveHideWeightTracking(bool hidden) async {
    _prefs = _prefs.copyWith(hideWeightTracking: hidden);
  }

  @override
  Future<void> saveLengthUnit(LengthUnit unit) async {
    _prefs = _prefs.copyWith(lengthUnit: unit);
  }

  @override
  Future<void> saveLocale(Locale? locale) async {
    _prefs = _prefs.copyWith(locale: locale, clearLocale: locale == null);
  }

  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async {
    _prefs = _prefs.copyWith(lockVaultOnAppOpen: enabled);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _prefs = _prefs.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveWeightUnit(WeightUnit unit) async {
    _prefs = _prefs.copyWith(weightUnit: unit);
  }

  @override
  Future<void> saveBodyProfileCompleted(bool completed) async {
    _prefs = _prefs.copyWith(bodyProfileCompleted: completed);
  }

  @override
  Future<void> saveCameraConsent({
    required bool privacyAcknowledged,
    required bool externalAiConsentGranted,
  }) async {
    _prefs = _prefs.copyWith(
      cameraPrivacyAcknowledged: privacyAcknowledged,
      externalAiConsentGranted: externalAiConsentGranted,
    );
  }

  @override
  Future<void> saveMirrorExperienceMode(MirrorExperienceMode mode) async {
    _prefs = _prefs.copyWith(mirrorExperienceMode: mode);
  }
}

class _FakeBillingRepo implements BillingRepository {
  bool restoreCalled = false;

  @override
  Future<BillingOperationResult> restorePurchases() async {
    restoreCalled = true;
    return const BillingOperationResult(
      status: BillingOutcomeStatus.updated,
      verifiedPlan: PlanTier.pro,
    );
  }

  @override
  Future<BillingOperationResult> selectPlan({
    required BillingPeriod period,
  }) async => const BillingOperationResult(
    status: BillingOutcomeStatus.updated,
    verifiedPlan: PlanTier.pro,
  );
}

void main() {
  testWidgets(
    'enableShowcaseConsentGate redirects unacknowledged user from /showcase to /showcase/consent, then unlocks shell and paywall',
    (tester) async {
      final authRepo = _FakeAuthRepo();
      final auth = AuthenticationController(authRepo);
      final boundaryRepo = _FakeBoundaryRepo(plan: PlanTier.free);
      final boundary = AccountBoundaryController(boundaryRepo);
      final prefs = PreferencesController(_FakePreferencesRepo());
      final workspace = WorkspaceController(_FakeWorkspaceRepo());

      authRepo.emitVerified('uid-e2e');
      await boundary.syncForUser('uid-e2e');
      await tester.pump();

      final router = createAppRouter(
        authentication: auth,
        accountBoundary: boundary,
        preferences: prefs,
        workspace: workspace,
        checkDeviceLockAvailable: () async => true,
        enableShowcaseConsentGate: true,
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Navigate to /showcase before consent -> redirected to /showcase/consent.
      router.go('/showcase');
      await tester.pumpAndSettle();
      expect(find.byType(SnaparaOnboardingConsentScreen), findsOneWidget);

      // Acknowledge disclaimer & continue -> lands on SnaparaShowcaseShell.
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue to Capture'));
      await tester.pumpAndSettle();
      expect(find.byType(SnaparaShowcaseShell), findsOneWidget);

      // Navigate to /showcase/paywall -> renders SnaparaPaywallScreen.
      router.go('/showcase/paywall');
      await tester.pumpAndSettle();
      expect(find.byType(SnaparaPaywallScreen), findsOneWidget);

      router.dispose();
      auth.dispose();
      boundary.dispose();
      prefs.dispose();
      workspace.dispose();
      authRepo.dispose();
    },
  );

  test(
    'BillingControllerAdapter delegates restorePurchases and reflects Pro status',
    () async {
      final boundaryRepo = _FakeBoundaryRepo(plan: PlanTier.free);
      final boundary = AccountBoundaryController(boundaryRepo);
      await boundary.syncForUser('uid-e2e');

      final billingRepo = _FakeBillingRepo();
      final billing = BillingController(
        billingRepo,
        onAccountVerifiedRefresh: () async {
          boundaryRepo.plan = PlanTier.pro;
          await boundary.syncForUser('uid-e2e');
        },
      );

      final adapter = BillingControllerAdapter(
        accountBoundary: boundary,
        billing: billing,
      );

      final initial = await adapter.readBillingStatus();
      expect(initial.isPro, isFalse);

      boundaryRepo.plan = PlanTier.pro;
      await boundary.syncForUser(null);
      await boundary.syncForUser('uid-e2e');
      final restored = await adapter.restorePurchases();
      expect(billingRepo.restoreCalled, isTrue);
      expect(restored.isPro, isTrue);

      billing.dispose();
      boundary.dispose();
    },
  );

  testWidgets(
    'SnaparaStateView offline/App Check/network states and OAuth re-auth deletion modal work end-to-end',
    (tester) async {
      for (final kind in [
        SnaparaViewStateKind.offline,
        SnaparaViewStateKind.appCheckError,
        SnaparaViewStateKind.networkError,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SnaparaStateView(kind: kind, onRetry: () {}),
            ),
          ),
        );
        expect(find.text('Try Again'), findsOneWidget);
      }

      // OAuth re-auth account deletion confirmation modal.
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaAccountVaultScreen(isOnline: false)),
      );
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      expect(find.text('Re-authenticate to Delete Account'), findsOneWidget);

      // Confirm Delete is disabled until OAuth re-auth checkbox is checked.
      await tester.tap(find.text('Confirm Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Re-authenticate to Delete Account'), findsOneWidget);

      await tester.tap(find.text('Confirm recent OAuth sign-in verification'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Re-authenticate to Delete Account'), findsNothing);
    },
  );
}
