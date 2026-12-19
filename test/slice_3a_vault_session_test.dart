import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/private_storage/presentation/private_vault_session_controller.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidPreferencesRepository', () {
    const channel = MethodChannel('app.snapara/preferences');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('falls back safely when platform channel is absent', () async {
      final repo = AndroidPreferencesRepository(channel: channel);
      expect(await repo.load(), const AppPreferences());
      await repo.saveThemeMode(ThemeMode.dark);
      await repo.saveLocale(const Locale('pt', 'BR'));
    });

    test('persists and restores ThemeMode and all 10 supported locales', () async {
      final store = <String, String>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'load':
                return <String, String>{
                  'themeMode': store['themeMode'] ?? 'system',
                  'locale': store['locale'] ?? '',
                };
              case 'saveThemeMode':
                store['themeMode'] =
                    (call.arguments as Map<Object?, Object?>)['mode']!
                        as String;
                return null;
              case 'saveLocale':
                store['locale'] =
                    (call.arguments as Map<Object?, Object?>)['locale']!
                        as String;
                return null;
              default:
                return null;
            }
          });

      final repo = AndroidPreferencesRepository(channel: channel);
      await repo.saveThemeMode(ThemeMode.light);
      for (final (locale, encoded) in [
        (const Locale('en'), 'en'),
        (const Locale('es'), 'es'),
        (const Locale('pt'), 'pt'),
        (const Locale('de'), 'de'),
        (const Locale('zh'), 'zh'),
        (const Locale('vi'), 'vi'),
        (const Locale('id'), 'id'),
        (const Locale('th'), 'th'),
        (const Locale('hi'), 'hi'),
        (const Locale('fr'), 'fr'),
      ]) {
        await repo.saveLocale(locale);
        expect(store['locale'], encoded);
        final loaded = await repo.load();
        expect(loaded.themeMode, ThemeMode.light);
        expect(loaded.locale, locale);
      }

      // Legacy pt_BR persisted value migrates cleanly to pt.
      store['locale'] = 'pt_BR';
      expect((await repo.load()).locale, const Locale('pt'));

      await repo.saveLocale(null);
      expect(store['locale'], '');
      expect((await repo.load()).locale, isNull);
    });
  });

  group('AndroidPrivateVaultGateway channel protocol', () {
    const channel = MethodChannel('app.snapara/private_vault');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('rejects synthetic identities and maps credentialRequired to locked', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'authenticateUser') {
              throw PlatformException(code: 'credentialRequired');
            }
            return null;
          });

      final gateway = AndroidPrivateVaultGateway(channel: channel);
      await expectLater(
        gateway.open((
          environment: StorageEnvironment.syntheticTest,
          account: 'fixture-user',
        )),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.locked,
          ),
        ),
      );
      await expectLater(
        gateway.authenticateUser(
          account: 'realUserUid01',
          title: 'Unlock',
          subtitle: 'Confirm',
        ),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.locked,
          ),
        ),
      );
    });
  });

  group('PrivateVaultSessionController', () {
    test('enforces biometric presence, revokes on background, and clears on sign-out', () async {
      final gateway = _FakeVaultGateway();
      final session = PrivateVaultSessionController(
        gateway,
        observeAppLifecycle: false,
      );
      addTearDown(session.dispose);

      await session.syncAccount('firebaseUid_101', onlineVerified: true);
      expect(gateway.savedGrants['firebaseUid_101'], isNotNull);

      final overview = await session.openAndLoadOverview(
        uid: 'firebaseUid_101',
        isOnlineVerified: true,
        interactiveUnlock: false,
        promptTitle: 'Unlock',
        promptSubtitle: 'Verify device presence',
      );
      expect(overview.journeyCount, 2);
      expect(session.isVaultOpen, isTrue);
      expect(session.hasPresenceLease, isTrue);
      expect(gateway.openCalls, 1);

      // Going to background revokes foreground lease and closes native vault.
      session.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(session.isVaultOpen, isFalse);
      expect(session.hasPresenceLease, isFalse);
      expect(gateway.closeCalls, greaterThanOrEqualTo(1));

      // Returning to foreground requires another DevicePresence check.
      session.didChangeAppLifecycleState(AppLifecycleState.resumed);
      gateway.nextAuthResult = false;
      await expectLater(
        session.openAndLoadOverview(
          uid: 'firebaseUid_101',
          isOnlineVerified: true,
          interactiveUnlock: true,
          promptTitle: 'Unlock',
          promptSubtitle: 'Verify device presence',
        ),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.locked,
          ),
        ),
      );
      expect(session.userCanceledLastPrompt, isTrue);

      // Canceling stays locked for passive retries until user taps unlock.
      gateway.nextAuthResult = true;
      await expectLater(
        session.openAndLoadOverview(
          uid: 'firebaseUid_101',
          isOnlineVerified: true,
          interactiveUnlock: false,
          promptTitle: 'Unlock',
          promptSubtitle: 'Verify device presence',
        ),
        throwsA(isA<StorageException>()),
      );

      final unlocked = await session.openAndLoadOverview(
        uid: 'firebaseUid_101',
        isOnlineVerified: true,
        interactiveUnlock: true,
        promptTitle: 'Unlock',
        promptSubtitle: 'Verify device presence',
      );
      expect(unlocked.photoCount, 5);
      expect(session.isVaultOpen, isTrue);

      // Explicit sign-out closes vault and clears offline grant.
      await session.revokeAndClearAccount('firebaseUid_101');
      expect(session.isVaultOpen, isFalse);
      expect(gateway.savedGrants.containsKey('firebaseUid_101'), isFalse);
    });

    test('enforces 7-day monotonic clock and boot-session offline expiry', () async {
      final gateway = _FakeVaultGateway();
      final session = PrivateVaultSessionController(
        gateway,
        observeAppLifecycle: false,
      );
      addTearDown(session.dispose);

      // Record online grant at day 0.
      await session.syncAccount('firebaseUid_202', onlineVerified: true);
      expect(await session.hasValidOfflineGrant('firebaseUid_202'), isTrue);

      // 6 days, 23 hours later on same boot session -> still allowed.
      gateway.advanceClock(const Duration(days: 6, hours: 23));
      expect(await session.hasValidOfflineGrant('firebaseUid_202'), isTrue);

      // Cross 7 days -> expired!
      gateway.advanceClock(const Duration(hours: 2));
      expect(await session.hasValidOfflineGrant('firebaseUid_202'), isFalse);
      expect(session.lastOfflineDecision, OfflineAccessDecision.expired);

      await expectLater(
        session.openAndLoadOverview(
          uid: 'firebaseUid_202',
          isOnlineVerified: false,
          interactiveUnlock: true,
          promptTitle: 'Unlock',
          promptSubtitle: 'Verify',
        ),
        throwsA(isA<OfflineAccessExpiredException>()),
      );

      // Renew online, then simulate reboot (bootSession increments) -> unverifiableTime.
      gateway.advanceClock(Duration.zero, wallShift: Duration.zero);
      await session.recordOnlineVerification('firebaseUid_202');
      expect(await session.hasValidOfflineGrant('firebaseUid_202'), isTrue);

      gateway.bootSession += 1;
      expect(await session.hasValidOfflineGrant('firebaseUid_202'), isFalse);
      expect(
        session.lastOfflineDecision,
        OfflineAccessDecision.unverifiableTime,
      );
    });
  });

  testWidgets(
    'MyApp enters directly by default (even without biometric prompt), requires Unlock Vault when lockVaultOnAppOpen is enabled, and enforces offline grant policy',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _FakeVaultGateway();
      addTearDown(auth.close);

      // Default lockVaultOnAppOpen == false: verified user enters straight into workspace
      // with encrypted SQLCipher vault open, without triggering BiometricPrompt.
      gateway.nextAuthResult = false;
      gateway.credentialConfigured = false;
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _ActiveAccountBoundaryRepository(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: gateway,
          observeAppLifecycle: false,
        ),
      );

      auth.checks['uid-offline-test'] = () async => true;
      auth.emitAccount('uid-offline-test');
      await tester.pumpAndSettle();
      expect(find.text('Create My Mirror'), findsOneWidget);
      expect(gateway.authCalls, 0);
      expect(gateway.opened?.account, 'uid-offline-test');
      expect(gateway.savedGrants['uid-offline-test'], isNotNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // When lockVaultOnAppOpen == true: pausing closes vault and resuming requires Unlock Vault.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final lifecycleAuth = _FakeAuthRepo();
      addTearDown(lifecycleAuth.close);
      final lockedPrefs = LocalMemoryPreferencesRepository();
      await lockedPrefs.saveLockVaultOnAppOpen(true);
      gateway.credentialConfigured = true;
      gateway.nextAuthResult = true;
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('lifecycle-app'),
          authentication: lifecycleAuth,
          accountBoundary: const _ActiveAccountBoundaryRepository(),
          preferences: lockedPrefs,
          vaultGateway: gateway,
        ),
      );
      lifecycleAuth.checks['uid-offline-test'] = () async => true;
      lifecycleAuth.emitAccount('uid-offline-test');
      await tester.pumpAndSettle();
      expect(find.text('No journey started yet'), findsOneWidget);

      gateway.nextAuthResult = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(gateway.opened, isNull);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Biometric Unlock'), findsOneWidget);
      expect(find.text('No journey started yet'), findsNothing);

      // Protected /profile sub-route redirects to Unlock Vault while locked.
      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
              as GoRouter;
      router.go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Biometric Unlock'), findsOneWidget);

      gateway.nextAuthResult = true;
      await tester.tap(find.text('Biometric Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('No journey started yet'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // Re-mount cleanly while offline with valid <7d sealed grant stored on gateway.
      final offlineAuth = _FakeAuthRepo();
      addTearDown(offlineAuth.close);
      offlineAuth.checks['uid-offline-test'] = () async =>
          throw StateError('offline');

      await tester.pumpWidget(
        MyApp(
          authentication: offlineAuth,
          accountBoundary: const _ActiveAccountBoundaryRepository(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: gateway,
          observeAppLifecycle: false,
        ),
      );

      gateway.nextAuthResult = true;
      offlineAuth.emitAccount('uid-offline-test');
      await tester.pumpAndSettle();
      expect(find.text('Create My Mirror'), findsOneWidget);

      // Expire the offline grant, trigger verification refresh while still offline -> fails closed!
      gateway.advanceClock(const Duration(days: 8));
      offlineAuth.emitAccount('uid-offline-test');
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Create My Mirror'), findsNothing);
    },
  );
}

final class _FakeVaultGateway implements PrivateVaultGateway {
  int bootSession = 7;
  Duration elapsed = const Duration(hours: 2);
  DateTime wallTime = DateTime.utc(2026, 6, 1, 12, 0);
  bool credentialConfigured = true;
  bool deviceLocked = false;
  bool nextAuthResult = true;
  int authCalls = 0;
  int openCalls = 0;
  int closeCalls = 0;
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> savedGrants = {};

  void advanceClock(Duration delta, {Duration? wallShift}) {
    elapsed += delta;
    wallTime = wallTime.add(wallShift ?? delta);
  }

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: credentialConfigured,
    deviceLocked: deviceLocked,
    biometricOrCredentialAvailable: credentialConfigured,
    clock: (bootSession: bootSession, elapsed: elapsed, wallTime: wallTime),
  );

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async {
    authCalls++;
    return nextAuthResult;
  }

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async {
    savedGrants[account] = sample;
  }

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      savedGrants[account];

  @override
  Future<void> clearOfflineGrant(String account) async {
    savedGrants.remove(account);
  }

  @override
  Future<void> open(StorageIdentity identity) async {
    if (identity.environment != StorageEnvironment.production) {
      throw const StorageException(StorageFailure.locked);
    }
    openCalls++;
    opened = identity;
  }

  @override
  Future<void> close() async {
    closeCalls++;
    opened = null;
  }

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async {
    if (opened == null) {
      throw const StorageException(StorageFailure.locked);
    }
    return (journeyCount: 2, photoCount: 5, timelineEntryCount: 9);
  }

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
}

final class _FakeAuthRepo implements AuthenticationRepository {
  final _controller = StreamController<String?>.broadcast();
  final Map<String, Future<bool> Function()> checks = {};
  String? _current;

  void emitAccount(String? uid) {
    _current = uid;
    _controller.add(uid);
  }

  @override
  Stream<String?> get accountChanges => _controller.stream;

  @override
  String? get currentEmail => _current == null ? null : '$_current@snapara.test';

  @override
  Future<bool> checkEmailVerification(String uid) =>
      checks[uid]?.call() ?? Future.value(true);

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {
    emitAccount(null);
  }

  Future<void> close() => _controller.close();
}

final class _ActiveAccountBoundaryRepository
    implements AccountBoundaryRepository {
  const _ActiveAccountBoundaryRepository();

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
  );
}
