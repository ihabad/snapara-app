import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/private_storage/presentation/private_vault_session_controller.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/vault_backup_controller.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stage 2 authentication cooldown & stale response guards', () {
    test('enforces resend cooldown, blocks duplicates, and clears on account switch', () async {
      final repo = _MutableAuthRepository();
      final controller = AuthenticationController(
        repo,
        verificationResendCooldown: const Duration(seconds: 3),
      );
      addTearDown(() async {
        controller.dispose();
        await repo.close();
      });

      await Future<void>.delayed(Duration.zero);
      repo.emit('uid-alpha-1');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.stage, AuthenticationStage.unverified);

      await controller.resendVerification();
      expect(repo.resendCount, 1);
      expect(controller.resendCooldownSecondsRemaining, 3);
      expect(controller.canResendVerification, isFalse);

      // Duplicate tap during active cooldown must not call repository.
      await controller.resendVerification();
      expect(repo.resendCount, 1);

      // Switching account clears cooldown and lets new account resend.
      repo.emit('uid-beta-2');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.resendCooldownSecondsRemaining, 0);
      expect(controller.canResendVerification, isTrue);

      await controller.resendVerification();
      expect(repo.resendCount, 2);
      expect(controller.resendCooldownSecondsRemaining, 3);
    });

    test('triggers cooldown on tooManyRequests and discards stale in-flight verification', () async {
      final repo = _MutableAuthRepository();
      final controller = AuthenticationController(
        repo,
        verificationResendCooldown: const Duration(seconds: 10),
      );
      addTearDown(() async {
        controller.dispose();
        await repo.close();
      });

      repo.emit('uid-alpha-1');
      await Future<void>.delayed(Duration.zero);

      repo.nextResendError = const AuthFailure(AuthFailureReason.tooManyRequests);
      await controller.resendVerification();
      expect(controller.notice, AuthenticationNotice.failed);
      expect(controller.failureReason, AuthFailureReason.tooManyRequests);
      expect(controller.resendCooldownSecondsRemaining, 10);

      // Reset on signOut and verify stale resend completion cannot mutate signed-out state.
      await controller.signOut();
      expect(controller.resendCooldownSecondsRemaining, 0);

      repo.emit('uid-alpha-1');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final gate = Completer<void>();
      repo.resendCompleter = gate;
      final inFlight = controller.resendVerification();
      await Future<void>.delayed(Duration.zero);
      await controller.signOut();
      gate.complete();
      await inFlight;

      expect(controller.stage, AuthenticationStage.signedOut);
      expect(controller.notice, AuthenticationNotice.none);
      expect(controller.resendCooldownSecondsRemaining, 0);
    });
  });

  group('Stage 2 password policy, Sign-In compatibility & VerifyEmail UI', () {
    testWidgets('Create Account enforces 8+ chars with letter + digit/symbol while Sign In accepts legacy passwords', (tester) async {
      final repo = _MutableAuthRepository()..emitSignedOutOnSubscribe();
      addTearDown(repo.close);

      await tester.pumpWidget(MyApp(authentication: repo));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Open Screen 06 Log In from Screen 02 Welcome.
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // Existing legacy account (>=6 chars) still submits on Log In.
      final signInFields = find.byType(TextFormField);
      await tester.enterText(signInFields.at(0), 'legacy@example.com');
      await tester.enterText(signInFields.at(1), '123456');
      await tester.ensureVisible(find.text('Log In').last);
      await tester.tap(find.text('Log In').last);
      await tester.pumpAndSettle();
      expect(repo.lastSignInPassword, '123456');

      // Switch to Create Account (Name, Email, Password) and test weak passwords.
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();

      Future<void> submitWithPassword(String password) async {
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Alex');
        await tester.enterText(fields.at(1), 'newuser@example.com');
        await tester.enterText(fields.at(2), password);
        await tester.ensureVisible(find.text('Create Account').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create Account').last);
        await tester.pumpAndSettle();
      }

      // 6 chars rejected
      await submitWithPassword('abc123');
      expect(
        find.text('Use at least 8 characters with a letter and a number or symbol.'),
        findsOneWidget,
      );
      // 8+ all letters rejected
      await submitWithPassword('abcdefgh');
      expect(
        find.text('Use at least 8 characters with a letter and a number or symbol.'),
        findsOneWidget,
      );
      // 8+ all digits rejected
      await submitWithPassword('12345678');
      expect(
        find.text('Use at least 8 characters with a letter and a number or symbol.'),
        findsOneWidget,
      );
      // Strong >=8 chars with letter + digit accepted
      await submitWithPassword('Snapara9');
      expect(repo.lastRegisteredPassword, 'Snapara9');
    });

    testWidgets('Verify Email shows cooldown button at 320x568 with 200% text scaling without overflow', (tester) async {
      final repo = _MutableAuthRepository()..emitOnSubscribe('uid-verify-1');
      addTearDown(repo.close);

      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: MyApp(authentication: repo),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Resend Code'));
      await tester.tap(find.text('Resend Code'));
      await tester.pump();

      expect(find.textContaining('Resend Code (60s)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('all 6 launch locales + base fallback provide authWeakPassword and cooldown strings', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final s = lookupAppLocalizations(locale);
        expect(s.authWeakPassword.isNotEmpty, isTrue);
        expect(s.authResendVerificationCooldown(45), contains('45'));
      }
    });
  });

  group('Stage 1 Flutter SAF operation binding', () {
    const mediaChannel = MethodChannel('app.snapara/vault_media');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(mediaChannel, null);
    });

    test('passes explicit operation names for backup, restore, zip, and export save', () async {
      final calls = <(String, Map<Object?, Object?>?)>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(mediaChannel, (call) async {
            calls.add((call.method, call.arguments as Map<Object?, Object?>?));
            if (call.method == 'pickSaveDocument' ||
                call.method == 'pickOpenDocument') {
              return 'tok-123';
            }
            return null;
          });

      final gw = _NoopCatalogGateway();
      final repo = VaultStudioAndBackupRepository(
        gw,
        mediaChannel: mediaChannel,
      );

      await repo.pickBackupSaveToken('vault.snaparabak');
      await repo.pickBackupOpenToken();
      await repo.pickZipSaveToken('photos.zip');
      await repo.saveExportArtifactToDevice(
        const GeneratedExportArtifact(
          ticket: 'card_0123456789ab.png',
          byteCount: 10,
          mimeType: 'image/png',
        ),
        suggestedFileName: 'card.png',
      );

      expect(calls[0].$1, 'pickSaveDocument');
      expect(calls[0].$2?['operation'], 'backup_save');
      expect(calls[1].$1, 'pickOpenDocument');
      expect(calls[1].$2?['operation'], 'backup_restore');
      expect(calls[2].$1, 'pickSaveDocument');
      expect(calls[2].$2?['operation'], 'zip_export');
      expect(calls[3].$1, 'pickSaveDocument');
      expect(calls[3].$2?['operation'], 'export_save');
    });
  });

  group('Workspace & storage diagnostics lease recovery', () {
    const vaultChannel = MethodChannel('app.snapara/private_vault');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(vaultChannel, null);
    });

    test('gateway lease invalidation resets PrivateVaultSessionController.isVaultOpen', () async {
      var failListWithLocked = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(vaultChannel, (call) async {
            switch (call.method) {
              case 'readDevicePrivacyFacts':
                return <String, Object?>{
                  'credentialConfigured': true,
                  'deviceLocked': false,
                  'biometricOrCredentialAvailable': true,
                  'bootSession': 1,
                  'elapsedMs': 1000,
                  'wallMs': 1750000000000,
                };
              case 'open':
                return 'lease-v1';
              case 'loadWorkspaceOverview':
                return <String, Object?>{
                  'journeyCount': 1,
                  'photoCount': 0,
                  'timelineCount': 0,
                };
              case 'listLifestyleDay':
                if (failListWithLocked) {
                  failListWithLocked = false;
                  throw PlatformException(code: 'locked');
                }
                return <String, Object?>{
                  'nutrition': <Object?>[],
                  'sleep': <Object?>[],
                  'activities': <Object?>[],
                  'habits': <Object?>[],
                };
              default:
                return null;
            }
          });

      final gw = AndroidPrivateVaultGateway(channel: vaultChannel);
      final session = PrivateVaultSessionController(
        gw,
        observeAppLifecycle: false,
      );
      addTearDown(session.dispose);

      await session.openAndLoadOverview(
        uid: 'uidRecoveryTest01',
        isOnlineVerified: true,
        interactiveUnlock: false,
        promptTitle: 'Unlock',
        promptSubtitle: 'Confirm',
        requireBiometricUnlock: false,
      );
      expect(session.isVaultOpen, isTrue);

      await expectLater(
        gw.invokeCatalog<Map<Object?, Object?>>('listLifestyleDay'),
        throwsA(isA<StorageException>()),
      );
      expect(session.isVaultOpen, isFalse);

      // Re-open works cleanly once session invalidation synced state.
      await session.openAndLoadOverview(
        uid: 'uidRecoveryTest01',
        isOnlineVerified: true,
        interactiveUnlock: false,
        promptTitle: 'Unlock',
        promptSubtitle: 'Confirm',
        requireBiometricUnlock: false,
      );
      expect(session.isVaultOpen, isTrue);
    });

    test('VaultBackupController separates operation error from diagnosticsError', () async {
      final gw = _NoopCatalogGateway();
      final repo = VaultStudioAndBackupRepository(gw);
      final controller = VaultBackupController(repo);
      addTearDown(controller.dispose);

      await controller.loadDiagnostics();
      expect(controller.diagnostics, isNotNull);
      expect(controller.diagnosticsError, isNull);

      // Validation/operation failure sets error without triggering diagnosticsError.
      await controller.createEncryptedBackup(
        password: 'short',
        enableRecoveryKey: true,
        suggestedFileName: 'snapara.snaparabak',
      );
      expect(controller.error, StorageFailure.invalidMedia);
      expect(controller.diagnosticsError, isNull);
    });

    testWidgets('MyApp automatically recovers when transient locked occurs on Lifestyle/Progress/Storage', (tester) async {
      var openCalls = 0;
      var failOnceLifestyle = true;
      var failOnceProgress = true;
      var failOnceDiag = true;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(vaultChannel, (call) async {
            switch (call.method) {
              case 'readDevicePrivacyFacts':
                return <String, Object?>{
                  'credentialConfigured': true,
                  'deviceLocked': false,
                  'biometricOrCredentialAvailable': true,
                  'bootSession': 1,
                  'elapsedMs': 1000,
                  'wallMs': 1750000000000,
                };
              case 'open':
                openCalls++;
                return 'lease-$openCalls';
              case 'loadWorkspaceOverview':
                return <String, Object?>{
                  'journeyCount': 1,
                  'photoCount': 0,
                  'timelineCount': 0,
                };
              case 'listJourneys':
                return <Map<String, Object?>>[
                  {
                    'id': '0123456789abcdef0123456789abcdef',
                    'title': '90-Day Fitness Reset',
                    'goalType': 'strength',
                    'startedAt': 1750000000000,
                    'durationDays': 90,
                    'createdAt': 1750000000000,
                    'updatedAt': 1750000000000,
                    'archived': false,
                  },
                ];
              case 'loadTodaySummary':
                return <String, Object?>{
                  'journey': {
                    'id': '0123456789abcdef0123456789abcdef',
                    'title': '90-Day Fitness Reset',
                    'goalType': 'strength',
                    'startedAt': 1750000000000,
                    'durationDays': 90,
                    'createdAt': 1750000000000,
                    'updatedAt': 1750000000000,
                    'archived': false,
                  },
                  'events': <Object?>[],
                  'photoCount': 0,
                  'activeDays': 0,
                  'streakDays': 0,
                };
              case 'listLifestyleDay':
                if (failOnceLifestyle) {
                  failOnceLifestyle = false;
                  throw PlatformException(code: 'locked');
                }
                return <String, Object?>{
                  'nutrition': <Object?>[],
                  'sleep': <Object?>[],
                  'activities': <Object?>[],
                  'habits': <Object?>[],
                };
              case 'listSleepRange':
                return <Object?>[];
              case 'listWeightRecords':
                if (failOnceProgress) {
                  failOnceProgress = false;
                  throw PlatformException(code: 'locked');
                }
                return <Object?>[];
              case 'listMeasurementRecords':
                return <Object?>[];
              case 'listCaptures':
              case 'listRecentlyDeleted':
              case 'listStudioProjects':
                return <Object?>[];
              case 'readVaultProfileSettings':
                return <String, Object?>{'showBmi': false};
              case 'queryStudioRangeSummary':
                return <String, Object?>{
                  'journey': {
                    'id': '0123456789abcdef0123456789abcdef',
                    'title': '90-Day Fitness Reset',
                    'goalType': 'strength',
                    'startedAt': 1750000000000,
                    'durationDays': 90,
                    'createdAt': 1750000000000,
                    'updatedAt': 1750000000000,
                    'archived': false,
                  },
                  'photos': <Object?>[],
                  'activeDays': 0,
                  'weights': <Object?>[],
                  'measurements': <Object?>[],
                  'nutritionCount': 0,
                  'sleepCount': 0,
                  'activityCount': 0,
                  'habitCompletedCount': 0,
                };
              case 'storageDiagnostics':
                if (failOnceDiag) {
                  failOnceDiag = false;
                  throw PlatformException(code: 'locked');
                }
                return <String, Object?>{
                  'originalsBytes': 1024,
                  'thumbnailsBytes': 512,
                  'catalogBytes': 4096,
                  'exportsVideoBytes': 0,
                  'exportsReportBytes': 0,
                  'tempBytes': 0,
                  'availableBytes': 1000000,
                  'exportFiles': <Object?>[],
                };
              default:
                return null;
            }
          });

      final auth = _VerifiedAuthRepository();
      addTearDown(auth.close);
      final gw = AndroidPrivateVaultGateway(channel: vaultChannel);
      final prefs = LocalMemoryPreferencesRepository();

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          vaultGateway: gw,
          preferences: prefs,
          observeAppLifecycle: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // Vault should have automatically re-opened on transient locked,
      // clearing any temporary error before settling on Today/Lifestyle/Progress.
      expect(openCalls, greaterThanOrEqualTo(2));
      expect(find.text('Could not open local workspace'), findsNothing);

      // Navigate to Journey -> Lifestyle & Mirror (Progress) tabs cleanly.
      await tester.tap(find.text('Journey'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lifestyle'));
      await tester.pumpAndSettle();
      expect(find.text('Could not open local workspace'), findsNothing);

      await tester.tap(find.text('Mirror'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(find.text('Could not open local workspace'), findsNothing);
    });
  });
}

final class _NoopCatalogGateway implements PrivateCatalogGateway {
  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async => null;
}

final class _MutableAuthRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? _uid;
  String? _initialUid;
  bool _emitInitial = false;
  int resendCount = 0;
  AuthFailure? nextResendError;
  Completer<void>? resendCompleter;
  String? lastSignInPassword;
  String? lastRegisteredPassword;

  void emitOnSubscribe(String uid) {
    _emitInitial = true;
    _initialUid = uid;
    _uid = uid;
  }

  void emitSignedOutOnSubscribe() {
    _emitInitial = true;
    _initialUid = null;
    _uid = null;
  }

  void emit(String? uid) {
    _uid = uid;
    _accounts.add(uid);
  }

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges =>
      _emitInitial ? _withInitialStream() : _accounts.stream;

  Stream<String?> _withInitialStream() async* {
    yield _initialUid;
    yield* _accounts.stream;
  }

  @override
  String? get currentEmail => 'alex@example.com';

  @override
  Future<bool> checkEmailVerification(String uid) async => false;

  @override
  Future<void> signIn(String email, String password) async {
    lastSignInPassword = password;
  }

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    lastRegisteredPassword = password;
  }

  @override
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> sendVerification() async {
    final err = nextResendError;
    nextResendError = null;
    if (err != null) throw err;
    final completer = resendCompleter;
    resendCompleter = null;
    if (completer != null) {
      await completer.future;
    }
    resendCount++;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    if (_uid != null) {
      _uid = null;
      _accounts.add(null);
    }
  }
}

final class _VerifiedAuthRepository implements AuthenticationRepository {
  @override
  Stream<String?> get accountChanges => Stream<String?>.value('uidRecovered123');

  @override
  String? get currentEmail => 'alex@example.com';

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
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  Future<void> close() async {}
}
