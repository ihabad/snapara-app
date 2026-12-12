import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/journeys/data/journey_repository.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/journeys/presentation/journey_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/private_storage/presentation/private_vault_session_controller.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/storage_backup_page.dart';
import 'package:snapara_app/features/reports/presentation/vault_backup_controller.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/settings/presentation/preferences_controller.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

class _SpyBackupRepo
    implements BackupAndDeletionRepository, SensitiveClipboardWriter {
  StorageFailure? nextRestoreFailure;
  int copySensitiveCalls = 0;
  String? lastCopiedKey;

  @override
  Future<void> clearExportCache() async {}

  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) async {
    return EncryptedBackupReceipt(
      createdAt: DateTime.utc(2026, 8, 1),
      mediaCount: 2,
      byteCount: 4096,
      recoveryKey: enableRecoveryKey ? 'deadbeef' * 8 : null,
    );
  }

  @override
  Future<void> deleteExportFile(String ticket) async {}

  @override
  Future<void> eraseLocalVault() async {}

  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) async {
    return ZipExportReceipt(
      exportedAt: DateTime.utc(2026, 8, 1),
      exportedCount: 0,
    );
  }

  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async {
    return const StorageDiagnostics(
      originalsBytes: 1024,
      thumbnailsBytes: 512,
      catalogBytes: 256,
      exportsVideoBytes: 0,
      exportsReportBytes: 0,
      tempBytes: 0,
      availableBytes: 1024 * 1024 * 1024,
      exportFiles: [],
    );
  }

  @override
  Future<String?> pickBackupOpenToken() async => 'open-token';

  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async =>
      'save-token';

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async => null;

  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async {
    return const LocalAccountDeletionOutcome(
      status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
      localVaultErased: true,
      backendRecordsErased: false,
    );
  }

  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) async {
    final failure = nextRestoreFailure;
    if (failure != null) throw StorageException(failure);
    return RestoreBackupReceipt(
      restoredAt: DateTime.utc(2026, 8, 1),
      mediaCount: 2,
    );
  }

  @override
  Future<void> copySensitiveText(
    String text, {
    String label = 'Recovery Key',
  }) async {
    copySensitiveCalls++;
    lastCopiedKey = text;
  }
}

class _FakePreferencesRepo
    implements PreferencesRepository, BackupAndPrivacyPreferencesStore {
  AppPreferences _prefs = const AppPreferences();

  @override
  Future<AppPreferences> load() async => _prefs;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _prefs = _prefs.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveLocale(Locale? locale) async {
    _prefs = _prefs.copyWith(locale: locale, clearLocale: locale == null);
  }

  @override
  Future<void> saveWeightUnit(WeightUnit unit) async {
    _prefs = _prefs.copyWith(weightUnit: unit);
  }

  @override
  Future<void> saveLengthUnit(LengthUnit unit) async {
    _prefs = _prefs.copyWith(lengthUnit: unit);
  }

  @override
  Future<void> saveHideWeightTracking(bool hidden) async {
    _prefs = _prefs.copyWith(hideWeightTracking: hidden);
  }

  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async {
    _prefs = _prefs.copyWith(lockVaultOnAppOpen: enabled);
  }

  @override
  Future<void> saveBackupReminderEnabled(bool enabled) async {
    _prefs = _prefs.copyWith(backupReminderEnabled: enabled);
  }

  @override
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) async {
    _prefs = _prefs.copyWith(
      facePrivacyMode: facePrivacyMode,
      hideIdentityOnExport: hideIdentityOnExport,
      hideDatesOnExport: hideDatesOnExport,
    );
  }

  @override
  Future<void> saveLastBackupAt(DateTime? timestamp) async {
    _prefs = _prefs.copyWith(lastBackupAt: timestamp);
  }
}

class _FakeAuthRepo implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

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
  Future<void> signInWithGoogle() => Future.value();

  @override
  Future<void> signInWithApple() => Future.value();

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}
}

class _FakeJourneyRepo implements JourneyRepository {
  @override
  Future<Journey> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool enforceSingleActive,
  }) => throw UnimplementedError();

  @override
  Future<List<Journey>> listJourneys({bool includeArchived = true}) async =>
      const [];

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

class _SpyVaultGateway
    implements
        PrivateVaultGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  int clearAllOfflineGrantsCalls = 0;
  final List<String> clearedAccounts = [];
  final List<bool> secureWindowCalls = [];

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async => true;

  @override
  Future<void> clearAllOfflineGrants() async {
    clearAllOfflineGrantsCalls++;
  }

  @override
  Future<void> clearOfflineGrant(String account) async {
    clearedAccounts.add(account);
  }

  @override
  Future<void> close() async {}

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 0,
    photoCount: 0,
    timelineEntryCount: 0,
  );

  @override
  Future<void> open(StorageIdentity identity) async {}

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(minutes: 5),
      wallTime: DateTime.utc(2026, 8, 1),
    ),
  );

  @override
  Future<Uint8List> readMedia(String id) async => Uint8List(0);

  @override
  Future<void> readOriginalToFile(String id, String destinationPath) async {}

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async => null;

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async {}

  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) async =>
      const StoredMedia(id: 'id1', sha256: 'abc', byteCount: 1);

  @override
  Future<StoredMedia> saveOriginalFile(String path) async =>
      const StoredMedia(id: 'id1', sha256: 'abc', byteCount: 1);

  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) async =>
      const StoredMedia(id: 't1', sha256: 'def', byteCount: 1);

  @override
  Future<void> setSecureWindow(bool secure) async {
    secureWindowCalls.add(secure);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Batch 1 security hardening', () {
    test('maps wrongAccount and wrongPassword platform error codes', () async {
      const channel = MethodChannel('app.snapara/private_vault_batch1_test');
      String nextError = 'wrongAccount';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'open') return 'lease-1';
            throw PlatformException(code: nextError);
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final gw = AndroidPrivateVaultGateway(channel: channel);
      await gw.open((
        environment: StorageEnvironment.production,
        account: 'uidA123456',
      ));

      await expectLater(
        gw.invokeCatalog<Object?>('restoreEncryptedBackup', {}),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.wrongAccount,
          ),
        ),
      );

      nextError = 'wrongPassword';
      await expectLater(
        gw.invokeCatalog<Object?>('restoreEncryptedBackup', {}),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.wrongPassword,
          ),
        ),
      );
    });

    test(
      'clears all offline grants on UID switch and explicit revocation',
      () async {
        final gateway = _SpyVaultGateway();
        final session = PrivateVaultSessionController(
          gateway,
          observeAppLifecycle: false,
        );
        addTearDown(session.dispose);

        await session.syncAccount('uidFirst123456', onlineVerified: true);
        expect(gateway.clearAllOfflineGrantsCalls, 0);

        await session.syncAccount('uidSecond654321', onlineVerified: true);
        expect(gateway.clearedAccounts, ['uidFirst123456']);
        expect(gateway.clearAllOfflineGrantsCalls, 1);

        await session.revokeAndClearAccount('uidSecond654321');
        expect(gateway.clearedAccounts, ['uidFirst123456', 'uidSecond654321']);
        expect(gateway.clearAllOfflineGrantsCalls, 2);
      },
    );

    testWidgets(
      'recovery key dialog does not auto-copy on Done and uses explicit sensitive copy',
      (tester) async {
        final clipboardWrites = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                final args = call.arguments as Map<Object?, Object?>?;
                clipboardWrites.add((args?['text'] as String?) ?? '');
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        final repo = _SpyBackupRepo();
        final backupCtrl = VaultBackupController(repo);
        final prefsCtrl = PreferencesController(_FakePreferencesRepo());
        final journeysCtrl = JourneyController(_FakeJourneyRepo());
        final authRepo = _FakeAuthRepo();
        final authCtrl = AuthenticationController(authRepo);
        addTearDown(() async {
          backupCtrl.dispose();
          prefsCtrl.dispose();
          journeysCtrl.dispose();
          authCtrl.dispose();
          await authRepo.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StorageAndBackupPage(
              backup: backupCtrl,
              preferences: prefsCtrl,
              journeys: journeysCtrl,
              auth: authCtrl,
              onVaultDataChanged: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Create encrypted backup'));
        await tester.tap(find.text('Create encrypted backup'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).last, 'StrongPass#2026');
        await tester.ensureVisible(find.text('Create encrypted backup').last);
        await tester.tap(find.text('Create encrypted backup').last);
        await tester.pumpAndSettle();

        // Recovery dialog should appear with explicit Copy key + Done actions.
        expect(find.text('Copy key'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        expect(repo.copySensitiveCalls, 0);
        expect(clipboardWrites, isEmpty);

        // Create another backup and explicitly tap Copy key.
        await tester.ensureVisible(find.text('Create encrypted backup'));
        await tester.tap(find.text('Create encrypted backup'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'StrongPass#2026');
        await tester.ensureVisible(find.text('Create encrypted backup').last);
        await tester.tap(find.text('Create encrypted backup').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Copy key'));
        await tester.pumpAndSettle();
        expect(repo.copySensitiveCalls, 1);
        expect(repo.lastCopiedKey, 'deadbeef' * 8);
        expect(clipboardWrites, isEmpty);
      },
    );

    testWidgets(
      'surfaces distinct localized restore errors for wrongAccount, wrongPassword, and corrupt backup',
      (tester) async {
        final repo = _SpyBackupRepo();
        final backupCtrl = VaultBackupController(repo);
        final prefsCtrl = PreferencesController(_FakePreferencesRepo());
        final journeysCtrl = JourneyController(_FakeJourneyRepo());
        final authRepo = _FakeAuthRepo();
        final authCtrl = AuthenticationController(authRepo);
        addTearDown(() async {
          backupCtrl.dispose();
          prefsCtrl.dispose();
          journeysCtrl.dispose();
          authCtrl.dispose();
          await authRepo.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StorageAndBackupPage(
              backup: backupCtrl,
              preferences: prefsCtrl,
              journeys: journeysCtrl,
              auth: authCtrl,
              onVaultDataChanged: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Restore encrypted backup'));
        await tester.tap(find.text('Restore encrypted backup'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).last, 'SomePassword1');

        repo.nextRestoreFailure = StorageFailure.wrongAccount;
        await tester.ensureVisible(find.text('Restore encrypted backup').last);
        await tester.tap(find.text('Restore encrypted backup').last);
        await tester.pumpAndSettle();
        expect(
          find.text('This backup belongs to a different account.'),
          findsOneWidget,
        );

        repo.nextRestoreFailure = StorageFailure.wrongPassword;
        await tester.ensureVisible(find.text('Restore encrypted backup').last);
        await tester.tap(find.text('Restore encrypted backup').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Incorrect password or recovery key.'),
          findsOneWidget,
        );

        repo.nextRestoreFailure = StorageFailure.integrity;
        await tester.ensureVisible(find.text('Restore encrypted backup').last);
        await tester.tap(find.text('Restore encrypted backup').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Backup file is corrupted or invalid.'),
          findsOneWidget,
        );
      },
    );

    test('all 6 locales include Batch 1 recovery copy and restore errors', () {
      for (final locale in const [
        Locale('en'),
        Locale('es'),
        Locale('id'),
        Locale('pt'),
        Locale('pt', 'BR'),
        Locale('th'),
        Locale('vi'),
      ]) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.backupCopyRecoveryKeyAction, isNotEmpty);
        expect(l10n.backupRestoreWrongAccountError, isNotEmpty);
        expect(l10n.backupRestoreWrongPasswordError, isNotEmpty);
        expect(l10n.backupRestoreCorruptError, isNotEmpty);
      }
    });
  });
}
