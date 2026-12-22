import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/premium_showcase/domain/snapara_showcase_contracts.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_showcase_controller.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_state_views.dart';

class _FakeAuthGateway implements SnaparaAuthGateway {
  @override
  Future<SnaparaAuthSession?> readSession() async => const SnaparaAuthSession(
    uid: 'user-1',
    emailVerified: true,
    isOnline: true,
  );

  @override
  Future<bool> reauthenticateForDeletion() async => true;
}

class _FakeVaultGateway implements SnaparaVaultLockGateway {
  _FakeVaultGateway({this.deviceLockAvailable = true});
  final bool deviceLockAvailable;
  bool _locked = false;

  @override
  Future<SnaparaVaultState> readVaultState() async => SnaparaVaultState(
    lockOnOpenEnabled: _locked,
    deviceLockAvailable: deviceLockAvailable,
    localMediaCount: 4,
  );

  @override
  Future<bool> setLockOnOpen(bool enabled) async {
    if (enabled && !deviceLockAvailable) return false;
    _locked = enabled;
    return true;
  }
}

class _FakeProgressRepo implements SnaparaProgressNutritionRepository {
  _FakeProgressRepo({this.totalCheckIns = 3, this.throwAppCheck = false});
  final int totalCheckIns;
  final bool throwAppCheck;

  @override
  Future<SnaparaCheckInSummary> loadSummary() async {
    if (throwAppCheck) {
      throw Exception('App Check token rejected');
    }
    return SnaparaCheckInSummary(
      totalCheckIns: totalCheckIns,
      mealsLoggedToday: 2,
      estimatedDailyKcal: 2050,
      habitStreakDays: 7,
    );
  }
}

class _FakeBillingGateway implements SnaparaBillingGateway {
  @override
  Future<SnaparaBillingStatus> readBillingStatus() async =>
      const SnaparaBillingStatus(
        isPro: false,
        inGracePeriod: false,
        planLabel: 'Free',
      );

  @override
  Future<SnaparaBillingStatus> restorePurchases() async =>
      const SnaparaBillingStatus(
        isPro: true,
        inGracePeriod: false,
        planLabel: 'Annual Pro',
      );
}

void main() {
  testWidgets(
    'SnaparaStateView renders loading, empty, offline, App Check, and network error states',
    (tester) async {
      var retried = false;
      for (final kind in SnaparaViewStateKind.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SnaparaStateView(
                kind: kind,
                onRetry: () => retried = true,
              ),
            ),
          ),
        );
        expect(find.byType(SnaparaStateView), findsOneWidget);
      }

      await tester.tap(find.text('Try Again'));
      expect(retried, isTrue);
    },
  );

  test(
    'SnaparaShowcaseController enforces device lock availability, detects App Check errors, and restores purchases',
    () async {
      final controller = SnaparaShowcaseController(
        authGateway: _FakeAuthGateway(),
        vaultGateway: _FakeVaultGateway(deviceLockAvailable: false),
        progressRepository: _FakeProgressRepo(totalCheckIns: 3),
        billingGateway: _FakeBillingGateway(),
      );

      await controller.loadAll();
      expect(controller.viewState, isNull);
      expect(controller.consentAccepted, isFalse);
      controller.acceptConsent();
      expect(controller.consentAccepted, isTrue);

      // Enabling vault lock without device lock must stay off.
      final enabled = await controller.toggleVaultLock(true);
      expect(enabled, isFalse);
      expect(controller.vaultState?.lockOnOpenEnabled, isFalse);

      // Restore purchases updates billing status.
      await controller.restorePurchases();
      expect(controller.billingStatus?.isPro, isTrue);

      controller.dispose();

      // App Check error surfaces as appCheckError state.
      final errController = SnaparaShowcaseController(
        authGateway: _FakeAuthGateway(),
        vaultGateway: _FakeVaultGateway(),
        progressRepository: _FakeProgressRepo(throwAppCheck: true),
        billingGateway: _FakeBillingGateway(),
      );
      await errController.loadAll();
      expect(errController.viewState, SnaparaViewStateKind.appCheckError);
      errController.dispose();
    },
  );
}
