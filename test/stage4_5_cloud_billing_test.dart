import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/features/authentication/data/app_check_bootstrap.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/data/firestore_account_boundary_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/account_boundary_controller.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/billing/data/billing_repository.dart';
import 'package:snapara_app/features/billing/data/store_billing_repository.dart';
import 'package:snapara_app/features/billing/domain/billing_plan.dart';
import 'package:snapara_app/features/billing/presentation/billing_controller.dart';
import 'package:snapara_app/features/billing/presentation/plan_billing_page.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/presentation/capture_tab_view.dart';
import 'package:snapara_app/features/capture/presentation/production_capture_controller.dart';
import 'package:snapara_app/features/journeys/data/journey_repository.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/journeys/presentation/journey_controller.dart';
import 'package:snapara_app/features/journeys/presentation/journey_sheet.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/account_deletion_helper.dart';
import 'package:snapara_app/features/reports/presentation/vault_backup_controller.dart';
import 'package:snapara_app/features/workspace/data/workspace_repository.dart';
import 'package:snapara_app/features/workspace/domain/workspace_section.dart';
import 'package:snapara_app/features/workspace/presentation/about_support_page.dart';
import 'package:snapara_app/features/workspace/presentation/workspace_controller.dart';
import 'package:snapara_app/features/workspace/presentation/workspace_shell_page.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Stage 4: App Check, Firestore Account Boundary & Reauth Deletion', () {
    test('AuthenticationController invalidates session to signedOut on sessionInvalidated but preserves unavailable on transient network error', () async {
      final authRepo = _FakeAuthRepo();
      addTearDown(authRepo.close);
      final controller = AuthenticationController(authRepo);
      addTearDown(controller.dispose);

      authRepo.nextCheckError = const AuthFailure(AuthFailureReason.network);
      authRepo.emit('uid-net');
      await Future<void>.delayed(Duration.zero);
      expect(controller.stage, AuthenticationStage.unavailable);
      expect(controller.cachedUid, 'uid-net');

      authRepo.nextCheckError = const AuthFailure(
        AuthFailureReason.sessionInvalidated,
      );
      await controller.refresh();
      expect(controller.stage, AuthenticationStage.signedOut);
      expect(controller.cachedUid, isNull);
      expect(controller.failureReason, AuthFailureReason.sessionInvalidated);
    });

    test('AppCheckBootstrap picks debug provider cleanly and never crashes on error', () async {
      bool? observedDebug;
      final ok = await AppCheckBootstrap.activate(
        isDebug: true,
        activator: ({required bool debugMode}) async {
          observedDebug = debugMode;
        },
      );
      expect(ok, isTrue);
      expect(observedDebug, isTrue);

      final failSafe = await AppCheckBootstrap.activate(
        isDebug: false,
        activator: ({required bool debugMode}) async {
          throw StateError('emulator-unavailable');
        },
      );
      expect(failSafe, isFalse);
    });

    test('FirestoreAccountBoundaryRepository auto-provisions, enforces active + future validUntil, and isolates obfuscated IDs', () async {
      final now = DateTime.utc(2026, 6, 15, 12);
      var provisioned = false;
      final repo = FirestoreAccountBoundaryRepository(
        clockUtc: () => now,
        snapshotReader: (uid, {required bool allowCacheFallback}) async {
          if (uid == 'uid-new' && !provisioned) {
            return const RemoteAccountSnapshot(
              userExists: false,
              entitlementExists: false,
              fromServer: true,
            );
          }
          if (uid == 'uid-new' && provisioned) {
            return RemoteAccountSnapshot(
              userExists: true,
              userData: const {
                'status': 'active',
                'username': 'alex_fit',
                'displayName': 'Alex',
              },
              entitlementExists: true,
              entitlementData: {
                'plan': 'pro',
                'validUntil': now.add(const Duration(days: 30)).toIso8601String(),
              },
              fromServer: true,
            );
          }
          if (uid == 'uid-expired') {
            return RemoteAccountSnapshot(
              userExists: true,
              userData: const {'status': 'active'},
              entitlementExists: true,
              entitlementData: {
                'plan': 'pro',
                'validUntil': now.subtract(const Duration(minutes: 1)).toIso8601String(),
              },
              fromServer: true,
            );
          }
          return const RemoteAccountSnapshot(
            userExists: true,
            userData: {'status': 'deletionPending'},
            entitlementExists: true,
            entitlementData: {'plan': 'pro'},
            fromServer: true,
          );
        },
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async {
          if (name == 'ensureAccountProvisioned') {
            provisioned = true;
            return const {
              'status': 'active',
              'plan': 'free',
              'obfuscatedAccountId': 'obf-uid-new',
            };
          }
          if (name == 'deleteUserAccount') {
            return const {'deleted': true};
          }
          return const {};
        },
      );

      final summary = await repo.fetchAccount('uid-new');
      expect(provisioned, isTrue);
      expect(summary?.status, AccountStatus.active);
      expect(summary?.plan, PlanTier.pro);
      expect(summary?.remoteVerified, isTrue);
      expect(await repo.fetchObfuscatedAccountId('uid-new'), 'obf-uid-new');

      final expired = await repo.fetchAccount('uid-expired');
      expect(expired?.status, AccountStatus.active);
      expect(expired?.plan, PlanTier.free);

      final pendingDelete = await repo.fetchAccount('uid-pending');
      expect(pendingDelete?.status, AccountStatus.deletionPending);
      expect(pendingDelete?.plan, PlanTier.free);
    });

    test('FirestoreAccountBoundaryRepository.deleteRemoteAccount distinguishes deleted, reauthRequired, and failed', () async {
      var mode = 'reauth';
      final repo = FirestoreAccountBoundaryRepository(
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async {
          if (mode == 'reauth') {
            throw FirebaseFunctionsException(
              code: 'failed-precondition',
              message: 'Recent login required',
            );
          }
          if (mode == 'error') {
            throw FirebaseFunctionsException(
              code: 'unavailable',
              message: 'Network down',
            );
          }
          return const {'deleted': true};
        },
      );

      expect(
        await repo.deleteRemoteAccount(),
        RemoteAccountDeletionOutcome.reauthRequired,
      );
      mode = 'error';
      expect(
        await repo.deleteRemoteAccount(),
        RemoteAccountDeletionOutcome.failed,
      );
      mode = 'ok';
      expect(
        await repo.deleteRemoteAccount(),
        RemoteAccountDeletionOutcome.deleted,
      );
    });

    test('VaultStudioAndBackupRepository preserves local encrypted vault when remote deletion fails or needs reauth', () async {
      final catalog = _FakeCatalogGateway();
      var remoteOutcome = RemoteAccountDeletionOutcome.failed;
      final repo = VaultStudioAndBackupRepository(
        catalog,
        deleteRemoteAccount: () async => remoteOutcome,
      );

      final failedOutcome = await repo.requestAccountDeletion(
        onlineVerified: true,
      );
      expect(failedOutcome.status, AccountDeletionStatus.failedPreservedLocal);
      expect(failedOutcome.localVaultErased, isFalse);
      expect(failedOutcome.backendRecordsErased, isFalse);
      expect(catalog.eraseCalls, 0);

      remoteOutcome = RemoteAccountDeletionOutcome.reauthRequired;
      final reauthOutcome = await repo.requestAccountDeletion(
        onlineVerified: true,
      );
      expect(reauthOutcome.status, AccountDeletionStatus.requiresOnlineReauth);
      expect(reauthOutcome.localVaultErased, isFalse);
      expect(catalog.eraseCalls, 0);

      remoteOutcome = RemoteAccountDeletionOutcome.deleted;
      final deletedOutcome = await repo.requestAccountDeletion(
        onlineVerified: true,
      );
      expect(deletedOutcome.status, AccountDeletionStatus.deletedAll);
      expect(deletedOutcome.localVaultErased, isTrue);
      expect(deletedOutcome.backendRecordsErased, isTrue);
      expect(catalog.eraseCalls, 1);
    });

    testWidgets('runAccountDeletionFlow prompts for password reauth, retries deletion, erases vault, and signs out', (tester) async {
      final authRepo = _FakeAuthRepo();
      addTearDown(authRepo.close);
      final auth = AuthenticationController(authRepo);
      addTearDown(auth.dispose);
      authRepo.emit('uid-user-1');
      await tester.pumpAndSettle();

      final catalog = _FakeCatalogGateway();
      var attempts = 0;
      final studioRepo = VaultStudioAndBackupRepository(
        catalog,
        deleteRemoteAccount: () async {
          attempts++;
          if (attempts == 1) return RemoteAccountDeletionOutcome.reauthRequired;
          return RemoteAccountDeletionOutcome.deleted;
        },
      );
      final backup = VaultBackupController(studioRepo);
      addTearDown(backup.dispose);
      var vaultClearedCallbacks = 0;

      await tester.pumpWidget(
        _localizedTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => runAccountDeletionFlow(
                context,
                auth: auth,
                backup: backup,
                onVaultDataChanged: () => vaultClearedCallbacks++,
              ),
              child: const Text('Start Delete'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Start Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm your password'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'CorrectPass#2026');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(authRepo.reauthPasswords, ['CorrectPass#2026']);
      expect(catalog.eraseCalls, 1);
      expect(vaultClearedCallbacks, 1);
      expect(
        find.text(
          'Your Snapara account and on-device encrypted vault have been deleted. Active store subscriptions must still be canceled in Google Play or Apple Settings.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(authRepo.signOutCalls, 1);
    });
  });

  group('Stage 5: Store Billing Verification, Offline Entitlements & Legal Links', () {
    test('StoreBillingRepository verifies purchases server-side before completing, rejects UID switches, and enforces offline expiry', () async {
      final now = DateTime.utc(2026, 6, 15, 12);
      String? currentUid = 'uid-buyer';
      final store = _FakeStoreClient();
      addTearDown(store.dispose);
      var verifyThrows = false;
      String? verifiedPayloadToken;

      final billingRepo = StoreBillingRepository(
        readCurrentUid: () => currentUid,
        fetchObfuscatedAccountId: (uid) async => 'obf-$uid',
        storeClient: store,
        packageName: 'app.snapara',
        clockUtc: () => now,
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async {
          if (name == 'verifyPlaySubscription') {
            if (verifyThrows) {
              throw FirebaseFunctionsException(
                code: 'permission-denied',
                message: 'Token mismatch',
              );
            }
            verifiedPayloadToken = data['purchaseToken'] as String?;
            return {
              'plan': 'pro',
              'status': 'SUBSCRIPTION_STATE_ACTIVE',
              'validUntilMs': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
            };
          }
          if (name == 'restorePlayPurchases') {
            return const {
              'plan': 'free',
              'status': 'NO_ACTIVE_SUBSCRIPTION',
              'validUntilMs': null,
            };
          }
          return const {};
        },
      );

      final prices = await billingRepo.fetchStorePrices();
      expect(prices.monthlyPrice, '\$9.99');
      expect(prices.annualPrice, '\$39.99');

      // Failed server verification must NOT complete the store purchase.
      verifyThrows = true;
      final failFuture = billingRepo.selectPlan(period: BillingPeriod.annual);
      await Future<void>.delayed(Duration.zero);
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.fail',
          productID: StoreBillingRepository.annualProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-fail',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.purchased,
        )..pendingCompletePurchase = true,
      );
      final failResult = await failFuture;
      expect(failResult.status, BillingOutcomeStatus.unavailable);
      expect(store.completedPurchaseIds, isEmpty);
      expect(billingRepo.resolveOfflinePlan('uid-buyer'), PlanTier.free);

      // Valid server verification completes purchase, binds obfuscated ID, and unlocks Pro for buyer UID only.
      verifyThrows = false;
      final okFuture = billingRepo.selectPlan(period: BillingPeriod.annual);
      await Future<void>.delayed(Duration.zero);
      expect(store.lastObfuscatedAccountId, 'obf-uid-buyer');
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.ok',
          productID: StoreBillingRepository.annualProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-ok',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.purchased,
        )..pendingCompletePurchase = true,
      );
      final okResult = await okFuture;
      expect(okResult.status, BillingOutcomeStatus.updated);
      expect(okResult.verifiedPlan, PlanTier.pro);
      expect(verifiedPayloadToken, 'tok-ok');
      expect(store.completedPurchaseIds, ['gpa.ok']);
      expect(billingRepo.resolveOfflinePlan('uid-buyer'), PlanTier.pro);
      expect(billingRepo.resolveOfflinePlan('uid-other'), PlanTier.free);
    });

    test('OfflineEntitlementSnapshot enforces 7-day offline grace, clock rollback guard, and validUntil', () {
      final now = DateTime.utc(2026, 6, 15, 12);
      final validUntil = DateTime.utc(2026, 7, 15, 12);
      final snapshot = OfflineEntitlementSnapshot(
        uid: 'uid-1',
        plan: PlanTier.pro,
        validUntilUtc: validUntil,
        verifiedAtUtc: now,
      );
      expect(
        snapshot.isEntitledFor(
          activeUid: 'uid-1',
          nowUtc: now.add(const Duration(days: 6, hours: 23)),
        ),
        isTrue,
      );
      expect(
        snapshot.isEntitledFor(
          activeUid: 'uid-1',
          nowUtc: now.add(const Duration(days: 7, seconds: 1)),
        ),
        isFalse,
      );
      // Wall-clock rollback before verifiedAt must fail closed.
      expect(
        snapshot.isEntitledFor(
          activeUid: 'uid-1',
          nowUtc: now.subtract(const Duration(minutes: 1)),
        ),
        isFalse,
      );
      expect(
        snapshot.isEntitledFor(
          activeUid: 'uid-1',
          nowUtc: validUntil,
        ),
        isFalse,
      );
    });

    test('FirestoreAccountBoundaryRepository offline cache fallback caps Pro at 7 days staleness and guards against clock rollback', () async {
      final now = DateTime.utc(2026, 6, 15, 12);
      final validUntil = DateTime.utc(2026, 12, 1, 0);
      var verifiedAt = now.subtract(const Duration(days: 8));
      final repo = FirestoreAccountBoundaryRepository(
        clockUtc: () => now,
        snapshotReader: (uid, {required bool allowCacheFallback}) async =>
            RemoteAccountSnapshot(
              userExists: true,
              userData: const {'status': 'active'},
              entitlementExists: true,
              entitlementData: {
                'plan': 'pro',
                'validUntil': validUntil.toIso8601String(),
                'verifiedAt': verifiedAt.toIso8601String(),
              },
              fromServer: false,
            ),
      );

      final staleOffline = await repo.fetchAccount('uid-offline');
      expect(staleOffline?.plan, PlanTier.free);
      expect(staleOffline?.remoteVerified, isFalse);

      verifiedAt = now.add(const Duration(hours: 1));
      final rollbackOffline = await repo.fetchAccount('uid-offline');
      expect(rollbackOffline?.plan, PlanTier.free);

      verifiedAt = now.subtract(const Duration(days: 2));
      final validOffline = await repo.fetchAccount('uid-offline');
      expect(validOffline?.plan, PlanTier.pro);
    });

    test('StoreBillingRepository handles pending purchases cleanly and reconciles interrupted purchases via BillingPendingMonitor', () async {
      final now = DateTime.utc(2026, 6, 15, 12);
      final store = _FakeStoreClient();
      addTearDown(store.dispose);
      final verifyCalls = <String>[];

      final repo = StoreBillingRepository(
        readCurrentUid: () => 'uid-pending',
        fetchObfuscatedAccountId: (uid) async => 'obf-$uid',
        storeClient: store,
        clockUtc: () => now,
        pendingSettlementWait: const Duration(milliseconds: 20),
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async {
          verifyCalls.add(data['purchaseToken'] as String);
          return {
            'plan': 'pro',
            'status': 'SUBSCRIPTION_STATE_ACTIVE',
            'validUntilMs': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
          };
        },
      );

      var monitorRefreshes = 0;
      final controller = BillingController(
        repo,
        onAccountVerifiedRefresh: () async {
          monitorRefreshes++;
        },
      );
      addTearDown(controller.dispose);

      // Slow PurchaseStatus.pending returns pendingConfirmation instead of hanging.
      final pendingFuture = controller.purchaseSelectedPlan();
      await Future<void>.delayed(Duration.zero);
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.pend',
          productID: StoreBillingRepository.annualProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-pending-late',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.pending,
        ),
      );
      final pendingResult = await pendingFuture;
      expect(pendingResult.status, BillingOutcomeStatus.pendingConfirmation);
      expect(verifyCalls, isEmpty);

      // Delayed/interrupted purchase settlement arrives outside checkout and auto-reconciles.
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.settled',
          productID: StoreBillingRepository.annualProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-settled',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.purchased,
        )..pendingCompletePurchase = true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(verifyCalls, ['tok-settled']);
      expect(store.completedPurchaseIds, ['gpa.settled']);
      expect(monitorRefreshes, 1);
      expect(repo.resolveOfflinePlan('uid-pending'), PlanTier.pro);
    });

    test('StoreBillingRepository uses a single serialized stream, deduplicates tokens, handles selective restore, and maps typed failure reasons', () async {
      final now = DateTime.utc(2026, 6, 15, 12);
      String? currentUid = 'uid-refactor';
      final store = _FakeStoreClient();
      addTearDown(store.dispose);

      var verifyCount = 0;
      Completer<void>? verifyGate;
      Object? callableError;
      Map<String, Object?> restoreResponse = {
        'plan': 'pro',
        'status': 'SUBSCRIPTION_STATE_ACTIVE',
        'productId': StoreBillingRepository.annualProductId,
        'validUntilMs': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
      };

      final repo = StoreBillingRepository(
        readCurrentUid: () => currentUid,
        fetchObfuscatedAccountId: (uid) async => 'obf-$uid',
        storeClient: store,
        clockUtc: () => now,
        postRestoreDrain: const Duration(milliseconds: 20),
        restoreWindow: const Duration(milliseconds: 200),
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async {
          final err = callableError;
          if (err != null) throw err;
          if (name == 'verifyPlaySubscription') {
            verifyCount++;
            final gate = verifyGate;
            if (gate != null) {
              await gate.future;
            }
            return {
              'plan': 'pro',
              'status': 'SUBSCRIPTION_STATE_ACTIVE',
              'validUntilMs': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
            };
          }
          if (name == 'restorePlayPurchases') {
            return restoreResponse;
          }
          return const {};
        },
      );
      addTearDown(repo.disposeMonitor);

      repo.startMonitoring();
      expect(store.streamListenerCount, 1);

      // 1) Duplicate token emission during checkout invokes verifyPlaySubscription only once.
      verifyGate = Completer<void>();
      final checkoutFuture = repo.selectPlan(period: BillingPeriod.annual);
      await Future<void>.delayed(Duration.zero);
      expect(store.streamListenerCount, 1);

      // Concurrent foreground action fails closed while checkout is active.
      final concurrentRestore = await repo.restorePurchases();
      expect(concurrentRestore.status, BillingOutcomeStatus.unavailable);
      expect(concurrentRestore.failureReason, BillingFailureReason.unknown);
      expect(store.streamListenerCount, 1);

      PurchaseDetails makePurchase(String id, String productId, String token, PurchaseStatus status) =>
          PurchaseDetails(
            purchaseID: id,
            productID: productId,
            verificationData: PurchaseVerificationData(
              localVerificationData: 'local',
              serverVerificationData: token,
              source: 'google_play',
            ),
            transactionDate: '1700000000000',
            status: status,
          )..pendingCompletePurchase = true;

      store.emitPurchase(
        makePurchase('gpa.dup1', StoreBillingRepository.annualProductId, 'tok-dup', PurchaseStatus.purchased),
      );
      store.emitPurchase(
        makePurchase('gpa.dup1', StoreBillingRepository.annualProductId, 'tok-dup', PurchaseStatus.purchased),
      );
      await Future<void>.delayed(Duration.zero);
      verifyGate.complete();
      verifyGate = null;

      final checkoutResult = await checkoutFuture;
      expect(checkoutResult.status, BillingOutcomeStatus.updated);
      expect(verifyCount, 1);
      expect(store.completedPurchaseIds, ['gpa.dup1']);
      expect(store.streamListenerCount, 1);

      // 2) Restore with empty store completes quickly via postRestoreDrain without completing anything.
      store.completedPurchaseIds.clear();
      final emptyRestore = await repo.restorePurchases();
      expect(emptyRestore.status, BillingOutcomeStatus.restoredNoActivePlan);
      expect(store.completedPurchaseIds, isEmpty);
      expect(store.streamListenerCount, 1);

      // 3) Restore returning free/no-active-plan does NOT complete pending purchases.
      restoreResponse = const {
        'plan': 'free',
        'status': 'NO_ACTIVE_SUBSCRIPTION',
        'validUntilMs': null,
      };
      store.onRestore = (_) async {
        store.emitPurchase(
          makePurchase('gpa.exp', StoreBillingRepository.annualProductId, 'tok-exp', PurchaseStatus.restored),
        );
      };
      final freeRestore = await repo.restorePurchases();
      expect(freeRestore.status, BillingOutcomeStatus.restoredNoActivePlan);
      expect(store.completedPurchaseIds, isEmpty);

      // 4) Restore returning Pro with productId completes only the matching product purchase.
      restoreResponse = {
        'plan': 'pro',
        'status': 'SUBSCRIPTION_STATE_ACTIVE',
        'productId': StoreBillingRepository.annualProductId,
        'validUntilMs': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
      };
      store.onRestore = (_) async {
        store.emitPurchase(
          makePurchase('gpa.other', StoreBillingRepository.monthlyProductId, 'tok-other', PurchaseStatus.restored),
        );
        store.emitPurchase(
          makePurchase('gpa.owned', StoreBillingRepository.annualProductId, 'tok-owned', PurchaseStatus.restored),
        );
      };
      final proRestore = await repo.restorePurchases();
      expect(proRestore.status, BillingOutcomeStatus.updated);
      expect(store.completedPurchaseIds, ['gpa.owned']);

      // 5) Error-reason mapping: canceled, network error, backendUnconfigured, accountMismatch, timeout, unauthenticated.
      store.onRestore = null;
      store.completedPurchaseIds.clear();

      final cancelFuture = repo.selectPlan(period: BillingPeriod.monthly);
      await Future<void>.delayed(Duration.zero);
      store.emitPurchase(
        makePurchase('gpa.can', StoreBillingRepository.monthlyProductId, 'tok-can', PurchaseStatus.canceled),
      );
      final cancelRes = await cancelFuture;
      expect(cancelRes.status, BillingOutcomeStatus.unavailable);
      expect(cancelRes.failureReason, BillingFailureReason.cancelled);
      expect(store.completedPurchaseIds, ['gpa.can']);

      final netErrFuture = repo.selectPlan(period: BillingPeriod.monthly);
      await Future<void>.delayed(Duration.zero);
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.net',
          productID: StoreBillingRepository.monthlyProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-net',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.error,
        )..error = IAPError(source: 'google_play', code: 'network_error', message: 'Network timeout'),
      );
      final netRes = await netErrFuture;
      expect(netRes.status, BillingOutcomeStatus.unavailable);
      expect(netRes.failureReason, BillingFailureReason.network);

      callableError = FirebaseFunctionsException(code: 'failed-precondition', message: 'Not configured');
      final backendUnconfiguredFuture = repo.selectPlan(period: BillingPeriod.annual);
      await Future<void>.delayed(Duration.zero);
      store.emitPurchase(
        makePurchase('gpa.pre', StoreBillingRepository.annualProductId, 'tok-pre', PurchaseStatus.purchased),
      );
      final backendUnconfigured = await backendUnconfiguredFuture;
      expect(backendUnconfigured.status, BillingOutcomeStatus.pendingStoreDeployment);
      expect(backendUnconfigured.failureReason, BillingFailureReason.backendUnconfigured);

      callableError = FirebaseFunctionsException(code: 'permission-denied', message: 'Foreign token');
      store.onRestore = (_) async {
        store.emitPurchase(
          makePurchase('gpa.for', StoreBillingRepository.annualProductId, 'tok-for', PurchaseStatus.restored),
        );
      };
      final foreignRestore = await repo.restorePurchases();
      expect(foreignRestore.status, BillingOutcomeStatus.restoredNoActivePlan);
      expect(foreignRestore.failureReason, BillingFailureReason.accountMismatch);

      callableError = TimeoutException('Callable timed out');
      final timeoutRestore = await repo.restorePurchases();
      expect(timeoutRestore.status, BillingOutcomeStatus.unavailable);
      expect(timeoutRestore.failureReason, BillingFailureReason.network);

      callableError = PlatformException(code: 'store_unavailable', message: 'Play unavailable');
      final platformErr = await repo.restorePurchases();
      expect(platformErr.status, BillingOutcomeStatus.unavailable);
      expect(platformErr.failureReason, BillingFailureReason.storeUnavailable);

      callableError = null;
      currentUid = null;
      final signedOutRes = await repo.selectPlan(period: BillingPeriod.annual);
      expect(signedOutRes.status, BillingOutcomeStatus.unavailable);
      expect(signedOutRes.failureReason, BillingFailureReason.unauthenticated);
    });

    testWidgets('PlanBillingPage loads localized Play Store prices and refreshes AccountBoundary on verified upgrade', (tester) async {
      var refreshCalls = 0;
      final boundary = AccountBoundaryController(
        _BoundaryStub(() async {
          refreshCalls++;
          return AccountSummary(
            uid: 'uid-1',
            status: AccountStatus.active,
            plan: refreshCalls > 1 ? PlanTier.pro : PlanTier.free,
            validUntil: refreshCalls > 1 ? DateTime.utc(2030, 1, 1) : null,
            remoteVerified: true,
          );
        }),
      );
      addTearDown(boundary.dispose);
      await boundary.syncForUser('uid-1');

      final store = _FakeStoreClient(
        monthlyPrice: 'R\$ 49,90',
        annualPrice: 'R\$ 199,90',
      );
      addTearDown(store.dispose);
      final repo = StoreBillingRepository(
        readCurrentUid: () => 'uid-1',
        fetchObfuscatedAccountId: (uid) async => 'obf-$uid',
        storeClient: store,
        callableInvoker: (name, {Map<String, Object?> data = const {}}) async => {
          'plan': 'pro',
          'status': 'SUBSCRIPTION_STATE_ACTIVE',
          'validUntilMs': DateTime.utc(2030, 1, 1).millisecondsSinceEpoch,
        },
      );
      final controller = BillingController(
        repo,
        onAccountVerifiedRefresh: boundary.retry,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(
          PlanBillingPage(accountBoundary: boundary, billing: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('R\$ 49,90'), findsWidgets);
      expect(find.text('500 monthly credits'), findsOneWidget);
      expect(find.text('1,500 monthly credits'), findsOneWidget);

      await tester.ensureVisible(find.text('Select Plan'));
      await tester.tap(find.text('Select Plan'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(store.lastObfuscatedAccountId, 'obf-uid-1');
      store.emitPurchase(
        PurchaseDetails(
          purchaseID: 'gpa.ui',
          productID: StoreBillingRepository.monthlyProductId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'tok-ui',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.purchased,
        )..pendingCompletePurchase = true,
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();

      expect(store.completedPurchaseIds, ['gpa.ui']);
      expect(refreshCalls, greaterThan(1));
      expect(controller.busy, isFalse);
      expect(controller.lastResult?.status, BillingOutcomeStatus.updated);
      expect(boundary.summary?.plan, PlanTier.pro);
      expect(find.text('Active Plan'), findsOneWidget);
      expect(find.textContaining('Active through'), findsOneWidget);
    });

    testWidgets('Milestone 2: WorkspaceShellPage shows offline banner with Verify online action, and CaptureTabView offers Start Journey CTA when empty', (tester) async {
      final authRepo = _FakeAuthRepo();
      addTearDown(authRepo.close);
      authRepo.nextCheckError = const AuthFailure(AuthFailureReason.network);
      final auth = AuthenticationController(authRepo);
      addTearDown(auth.dispose);

      final workspace = WorkspaceController(const _FakeReadyWorkspaceRepo());
      addTearDown(workspace.dispose);

      var verifyOnlineTaps = 0;
      await tester.pumpWidget(
        _localizedRouterApp(
          WorkspaceShellPage(
            currentTab: SnaparaTab.home,
            workspace: workspace,
            auth: auth,
            onVerifyOnline: () => verifyOnlineTaps++,
          ),
        ),
      );
      authRepo.emit('uid-offline-user');
      await tester.pump();
      await tester.runAsync(() => workspace.loadForUser('uid-offline-user'));
      await tester.pumpAndSettle();

      expect(find.text('Offline mode · On-device vault active'), findsOneWidget);
      await tester.ensureVisible(find.text('Verify online'));
      await tester.tap(find.text('Verify online'));
      await tester.pumpAndSettle();
      expect(verifyOnlineTaps, 1);

      final journeys = JourneyController(_EmptyJourneyRepo());
      addTearDown(journeys.dispose);
      final capture = ProductionCaptureController(
        VaultCaptureRepository(_FakeCatalogGateway()),
      );
      addTearDown(capture.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(
          Scaffold(
            body: SingleChildScrollView(
              child: CaptureTabView(journeys: journeys, capture: capture),
            ),
          ),
        ),
      );
      await tester.runAsync(() => journeys.load());
      await tester.pumpAndSettle();

      expect(find.text('Start your first journey'), findsOneWidget);
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();
      expect(find.byType(JourneySetupForm), findsOneWidget);
    });

    testWidgets('AboutSupportPage validates HTTPS links and falls back gracefully if browser launch returns false', (tester) async {
      for (final uri in [
        AboutSupportPage.privacyUri,
        AboutSupportPage.termsUri,
        AboutSupportPage.cookiesUri,
        AboutSupportPage.disclaimerUri,
        AboutSupportPage.subscriptionTermsUri,
        AboutSupportPage.accessibilityUri,
        AboutSupportPage.deleteAccountUri,
      ]) {
        expect(AboutSupportPage.isAllowedSnaparaUri(uri), isTrue);
      }
      expect(
        AboutSupportPage.isAllowedSnaparaUri(Uri.parse('http://snapara.app/terms')),
        isFalse,
      );
      expect(
        AboutSupportPage.isAllowedSnaparaUri(Uri.parse('https://evil.example/terms')),
        isFalse,
      );

      final launched = <Uri>[];
      var allowLaunch = false;
      await tester.pumpWidget(
        _localizedRouterApp(
          AboutSupportPage(
            launchExternalUri: (uri) async {
              launched.add(uri);
              return allowLaunch;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terms of Service'));
      await tester.pumpAndSettle();

      expect(launched, [AboutSupportPage.termsUri]);
      expect(find.textContaining('Flashframe Management LLC dba Snapara'), findsOneWidget);
      expect(find.textContaining('16. Contact: support@snapara.app'), findsOneWidget);
      expect(find.text('Open web page'), findsOneWidget);

      allowLaunch = true;
      await tester.ensureVisible(find.text('Open web page'));
      await tester.tap(find.text('Open web page'));
      await tester.pumpAndSettle();
      expect(launched.length, 2);
      expect(find.text('Open web page'), findsNothing);
    });

    testWidgets('AboutSupportPage Legal section opens all 7 Flashframe Management LLC documents across compact 320x568@200% and 6 locales', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: _localizedRouterApp(const AboutSupportPage()),
        ),
      );
      await tester.pumpAndSettle();

      final checks = <(String row, String snippet)>[
        ('Privacy Policy', '15. Updates & Contact'),
        ('Terms of Service', '16. Contact: support@snapara.app'),
        ('Cookie Policy', 'No Advertising Profiles'),
        ('Disclaimer', '5. Honest Photo Framing'),
        ('Subscription Terms', 'at least 24 hours'),
        ('Accessibility', 'WCAG 2.2 AA'),
        ('Data Retention & Deletion', 'Delete Account & Data'),
      ];

      for (final (row, snippet) in checks) {
        await tester.ensureVisible(find.text(row));
        await tester.tap(find.text(row));
        await tester.pumpAndSettle();
        expect(find.textContaining('Flashframe Management LLC dba Snapara'), findsOneWidget);
        expect(find.textContaining(snippet), findsOneWidget);
        expect(find.text('support@snapara.app'), findsWidgets);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }

      for (final locale in const [
        Locale('en'),
        Locale('es'),
        Locale('th'),
        Locale('id'),
        Locale('vi'),
        Locale('pt', 'BR'),
      ]) {
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(l10n.aboutPrivacyPolicyBody, contains('Flashframe Management LLC dba Snapara'));
        expect(l10n.aboutTermsBody, contains('support@snapara.app'));
        expect(l10n.aboutCookiePolicyBody, contains('2.0'));
        expect(l10n.aboutDisclaimerBody, contains('2.0'));
        expect(l10n.aboutSubscriptionTermsBody, contains('\$9.99'));
        expect(l10n.aboutAccessibilityBody, contains('WCAG 2.2 AA'));
        expect(l10n.aboutDataRetentionBody, contains('support@snapara.app'));
      }
    });
  });
}

Widget _localizedTestApp(Widget home) => MaterialApp(
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: home)),
);

Widget _localizedRouterApp(Widget home) => MaterialApp.router(
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  routerConfig: GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
    ],
  ),
);

final class _BoundaryStub implements AccountBoundaryRepository {
  _BoundaryStub(this._fn);
  final Future<AccountSummary?> Function() _fn;
  @override
  Future<AccountSummary?> fetchAccount(String uid) => _fn();
}

final class _FakeReadyWorkspaceRepo implements WorkspaceRepository {
  const _FakeReadyWorkspaceRepo();

  @override
  Future<WorkspaceOverview> loadOverview(String uid) async => WorkspaceOverview(
    uid: uid,
    localVaultReady: true,
    journeyCount: 0,
    photoCount: 0,
    timelineEntryCount: 0,
  );
}

final class _EmptyJourneyRepo implements JourneyRepository {
  @override
  Future<List<Journey>> listJourneys({bool includeArchived = true}) async =>
      const [];

  @override
  Future<Journey> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool enforceSingleActive,
  }) => throw UnimplementedError();

  @override
  Future<Journey> setArchived({
    required String id,
    required bool archived,
    required bool enforceSingleActive,
  }) => throw UnimplementedError();

  @override
  Future<Journey> updateJourney({
    required String id,
    required String title,
    required JourneyGoalType goalType,
    required int? durationDays,
  }) => throw UnimplementedError();
}

final class _FakeAuthRepo
    implements AuthenticationRepository, ReauthenticationCapable {
  final _controller = StreamController<String?>.broadcast();
  final List<String> reauthPasswords = [];
  int signOutCalls = 0;
  AuthFailure? nextCheckError;

  void emit(String? uid) => _controller.add(uid);

  @override
  Stream<String?> get accountChanges => _controller.stream;

  @override
  String? get currentEmail => 'user@snapara.app';

  @override
  Future<bool> checkEmailVerification(String uid) async {
    final err = nextCheckError;
    if (err != null) throw err;
    return true;
  }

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
  Future<void> signOut() async {
    signOutCalls++;
    _controller.add(null);
  }

  @override
  Future<void> reauthenticateWithPassword(String password) async {
    reauthPasswords.add(password);
  }

  @override
  Future<DateTime?> readLastAuthTimeUtc() async => DateTime.now().toUtc();

  Future<void> close() => _controller.close();
}

final class _FakeCatalogGateway implements PrivateCatalogGateway {
  int eraseCalls = 0;

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    if (method == 'eraseLocalVault') {
      eraseCalls++;
    }
    return null;
  }
}

final class _FakeStoreClient implements StorePurchaseClient {
  _FakeStoreClient({
    this.monthlyPrice = '\$9.99',
    this.annualPrice = '\$39.99',
  });

  final String monthlyPrice;
  final String annualPrice;
  int streamListenerCount = 0;
  late final _stream = StreamController<List<PurchaseDetails>>.broadcast(
    onListen: () => streamListenerCount++,
    onCancel: () => streamListenerCount--,
  );
  final List<String> completedPurchaseIds = [];
  String? lastObfuscatedAccountId;
  Future<void> Function(String? applicationUserName)? onRestore;

  void emitPurchase(PurchaseDetails details) => _stream.add([details]);

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _stream.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async => ProductDetailsResponse(
    productDetails: [
      ProductDetails(
        id: StoreBillingRepository.monthlyProductId,
        title: 'Snapara Pro Monthly',
        description: 'Monthly Pro',
        price: monthlyPrice,
        rawPrice: 9.99,
        currencyCode: 'USD',
      ),
      ProductDetails(
        id: StoreBillingRepository.annualProductId,
        title: 'Snapara Pro Annual',
        description: 'Annual Pro',
        price: annualPrice,
        rawPrice: 39.99,
        currencyCode: 'USD',
      ),
    ],
    notFoundIDs: const [],
  );

  @override
  Future<bool> buySubscription({
    required ProductDetails productDetails,
    required String obfuscatedAccountId,
  }) async {
    lastObfuscatedAccountId = obfuscatedAccountId;
    return true;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    lastObfuscatedAccountId = applicationUserName;
    if (onRestore != null) {
      await onRestore!(applicationUserName);
    }
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (purchase.purchaseID != null) {
      completedPurchaseIds.add(purchase.purchaseID!);
    }
  }

  Future<void> dispose() => _stream.close();
}
