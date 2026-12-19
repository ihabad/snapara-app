import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/account_boundary_controller.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/reports/presentation/storage_backup_page.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/settings/presentation/preferences_controller.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lockVaultOnAppOpen persistence', () {
    test('defaults to false and round-trips through AndroidPreferencesRepository', () async {
      final stored = <String, Object?>{};
      const channel = MethodChannel('app.snapara/preferences');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'load') {
              return <String, Object?>{
                'lockVaultOnAppOpen': stored['lockVaultOnAppOpen'] ?? false,
              };
            }
            if (call.method == 'saveLockVaultOnAppOpen') {
              final args = call.arguments as Map<Object?, Object?>;
              stored['lockVaultOnAppOpen'] = args['enabled'] as bool;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final repo = AndroidPreferencesRepository(channel: channel);
      final firstController = PreferencesController(repo);
      await Future<void>.delayed(Duration.zero);
      expect(firstController.loaded, isTrue);
      expect(firstController.lockVaultOnAppOpen, isFalse);

      await firstController.setLockVaultOnAppOpen(true);
      expect(firstController.lockVaultOnAppOpen, isTrue);
      firstController.dispose();

      final reloadedController = PreferencesController(repo);
      await Future<void>.delayed(Duration.zero);
      expect(reloadedController.loaded, isTrue);
      expect(reloadedController.lockVaultOnAppOpen, isTrue);
      reloadedController.dispose();
    });
  });

  group('Settings & Privacy UI toggle across locales, themes, and 320x568@200%', () {
    testWidgets('ProfilePage toggles lockVaultOnAppOpen cleanly at 320x568 @ 200%', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final prefs = PreferencesController(LocalMemoryPreferencesRepository());
      final authRepo = _FakeAuthRepo();
      final auth = AuthenticationController(authRepo);
      final boundary = AccountBoundaryController(const _FakeBoundaryRepo());
      addTearDown(() {
        prefs.dispose();
        auth.dispose();
        boundary.dispose();
        authRepo.close();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.dark,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: PrivacyTransparencyPage(
              preferences: prefs,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(prefs.lockVaultOnAppOpen, isFalse);
      final switchFinder = find.widgetWithText(
        SwitchListTile,
        'Require Vault Unlock on Open',
      );
      await tester.scrollUntilVisible(
        switchFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(prefs.lockVaultOnAppOpen, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PrivacyTransparencyPage renders localized toggle across all 6 locales', (
      tester,
    ) async {
      final prefs = PreferencesController(LocalMemoryPreferencesRepository());
      addTearDown(prefs.dispose);

      for (final locale in AppPreferences.supportedLocales) {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            theme: AppTheme.light,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: PrivacyTransparencyPage(preferences: prefs),
          ),
        );
        await tester.pumpAndSettle();
        final s = AppLocalizations.of(
          tester.element(find.byType(PrivacyTransparencyPage)),
        );
        final finder = find.text(s.lockVaultOnAppOpenLabel);
        expect(finder, findsOneWidget);
        expect(find.text(s.lockVaultOnAppOpenSubtitle), findsOneWidget);
      }

      final lastStrings = AppLocalizations.of(
        tester.element(find.byType(PrivacyTransparencyPage)),
      );
      final privacySwitch = find.widgetWithText(
        SwitchListTile,
        lastStrings.lockVaultOnAppOpenLabel,
      );
      await tester.ensureVisible(privacySwitch);
      await tester.pumpAndSettle();
      await tester.tap(privacySwitch);
      await tester.pumpAndSettle();
      expect(prefs.lockVaultOnAppOpen, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}

final class _FakeAuthRepo implements AuthenticationRepository {
  final _ctrl = StreamController<String?>.broadcast();
  @override
  Stream<String?> get accountChanges => _ctrl.stream;
  @override
  String? get currentEmail => 'alex@snapara.test';
  @override
  Future<bool> checkEmailVerification(String uid) async => true;
  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> register(String email, String password, {String? displayName}) async {}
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
  Future<void> close() => _ctrl.close();
}

final class _FakeBoundaryRepo implements AccountBoundaryRepository {
  const _FakeBoundaryRepo();
  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
  );
}
