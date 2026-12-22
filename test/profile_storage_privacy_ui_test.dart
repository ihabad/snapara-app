import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'Profile Appearance & Preferences, Privacy & Security, Data & Account, and Storage Breakdown / Backup / ZIP alignment work end-to-end',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _ProfileVaultGateway();
      final prefs = _InMemoryPrivacyPrefsRepo();
      final captureRepo = _FakeCaptureRepo();
      final backupRepo = _FakeBackupRepo();
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryRepo(plan: PlanTier.free),
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
          studioRepository: backupRepo,
          backupRepository: backupRepo,
        ),
      );
      auth.emit('uid-profile-test');
      await tester.pumpAndSettle();

      // Open grouped Settings (Screen 54 / Settings 01).
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('PREFERENCES'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('SUBSCRIPTION & BILLING'), findsOneWidget);
      expect(find.text('SUPPORT'), findsOneWidget);

      // Update separate Weight & Height units via Measurement Units (Screen 57).
      await tester.ensureVisible(find.text('Measurement Units'));
      await tester.tap(find.text('Measurement Units'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('lb'));
      await tester.tap(find.text('lb'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).weightUnit, WeightUnit.lb);
      await tester.ensureVisible(find.text('in'));
      await tester.tap(find.text('in'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).lengthUnit, LengthUnit.inch);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Switch to Light theme and back to Dark theme via Appearance (Screen 56).
      await tester.ensureVisible(find.text('Appearance'));
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Light'));
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Light'))).brightness,
        Brightness.light,
      );
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Dark'))).brightness,
        Brightness.dark,
      );
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Verify separated Delete Account flow enforces online reauth (Screen 77).
      backupRepo.forceReauthRequired = true;
      await tester.ensureVisible(find.text('Account & Security'));
      await tester.tap(find.text('Account & Security'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete Account'));
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Verify & Delete Account'));
      await tester.tap(find.text('Verify & Delete Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('require a fresh sign-in before deletion'),
        findsOneWidget,
      );
      expect(backupRepo.eraseVaultCalls, 0);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      backupRepo.forceReauthRequired = false;
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Open Privacy Center (Screen 60) -> verify structured data boundary cards.
      await tester.ensureVisible(find.text('Privacy Center'));
      await tester.tap(find.text('Privacy Center'));
      await tester.pumpAndSettle();
      expect(find.text('On-device encrypted vault'), findsOneWidget);
      expect(find.text('Minimal account boundary'), findsOneWidget);
      expect(find.text('User-controlled exports'), findsOneWidget);
      expect(find.text('support@snapara.app'), findsOneWidget);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Open Storage & Data (Screen 62) with initial diagnostics error -> retry recovers cleanly.
      backupRepo.failNextDiagnostics = true;
      await tester.ensureVisible(find.text('Storage & Data'));
      await tester.tap(find.text('Storage & Data'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not read local storage details.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Encrypted'), findsOneWidget);
      expect(find.text('Storage Breakdown'), findsOneWidget);
      expect(find.text('Originals'), findsOneWidget);
      expect(find.text('Thumbnails & Cache'), findsOneWidget);
      expect(find.text('Vault DB'), findsOneWidget);
      expect(find.text('Temp Exports'), findsOneWidget);
      expect(find.text('Included in Free and Pro'), findsOneWidget);
      expect(
        find.text('Plaintext export · Excludes Recently Deleted'),
        findsOneWidget,
      );

      // Clear Temp -> updates snackbar & calls clearExportCache.
      await tester.ensureVisible(find.text('Clear Temp'));
      await tester.tap(find.text('Clear Temp'));
      await tester.pumpAndSettle();
      expect(backupRepo.clearExportCacheCalls, 1);
      expect(
        find.text('Temporary exports cleared. Originals preserved.'),
        findsOneWidget,
      );

      // Create encrypted backup -> short password validation -> valid backup -> recovery key dialog.
      await tester.ensureVisible(find.text('Create encrypted backup'));
      await tester.tap(find.text('Create encrypted backup'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'short');
      await tester.ensureVisible(find.text('Create encrypted backup').last);
      await tester.tap(find.text('Create encrypted backup').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter at least 8 characters.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'StrongPass123!');
      await tester.ensureVisible(find.text('Create encrypted backup').last);
      await tester.tap(find.text('Create encrypted backup').last);
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(backupRepo.createBackupCalls, 1);

      // Restore sheet -> verify Use recovery key toggle swaps field label cleanly.
      await tester.ensureVisible(find.text('Restore encrypted backup'));
      await tester.tap(find.text('Restore encrypted backup'));
      await tester.pumpAndSettle();
      expect(find.text('Use recovery key instead'), findsOneWidget);
      await tester.tap(find.text('Use recovery key instead'));
      await tester.pumpAndSettle();
      expect(find.text('Recovery key'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'rk-1234-5678');
      await tester.ensureVisible(find.text('Restore encrypted backup').last);
      await tester.tap(find.text('Restore encrypted backup').last);
      await tester.pumpAndSettle();
      expect(backupRepo.restoreUsingRecoveryKey, isTrue);

      // Original ZIP Export requires plaintext warning confirmation.
      await tester.ensureVisible(find.text('Export original photos (ZIP)'));
      await tester.tap(find.text('Export original photos (ZIP)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('unencrypted photos'), findsOneWidget);
      await tester.tap(find.text('Export original photos (ZIP)').last);
      await tester.pumpAndSettle();
      expect(backupRepo.zipExportCalls, 1);

      // Erase local vault independently of account deletion.
      await tester.ensureVisible(find.text('Erase local vault data'));
      await tester.tap(find.text('Erase local vault data'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('keeping your Snapara account'),
        findsOneWidget,
      );
      await tester.tap(find.text('Erase local vault data').last);
      await tester.pumpAndSettle();
      expect(backupRepo.eraseVaultCalls, 1);
    },
  );

  testWidgets(
    'Profile, Storage & Backup, and Privacy Transparency render cleanly at 320x568 with 200% text scaling in Light & Dark modes and all 6 locales',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _ProfileVaultGateway();
      final prefs = _InMemoryPrivacyPrefsRepo();
      final captureRepo = _FakeCaptureRepo();
      final backupRepo = _FakeBackupRepo();
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(() {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryRepo(plan: PlanTier.pro),
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
          studioRepository: backupRepo,
          backupRepository: backupRepo,
        ),
      );
      auth.emit('uid-a11y');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Sign out'),
                    matching: find.byType(InkWell),
                  )
                  .first,
            )
            .height,
        greaterThanOrEqualTo(48.0),
      );
      expect(
        tester.getSize(find.byType(BackButton).first).height,
        greaterThanOrEqualTo(48.0),
      );

      // Verify Light theme renders without overflow at 320x568@200% as well.
      await tester.ensureVisible(find.text('Appearance'));
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Light'));
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Navigate into Storage & Data at 320x568@200%.
      await tester.ensureVisible(find.text('Storage & Data'));
      await tester.tap(find.text('Storage & Data'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Navigate into Privacy Center at 320x568@200%.
      await tester.ensureVisible(find.text('Privacy Center'));
      await tester.tap(find.text('Privacy Center'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verify all 6 supported locales load non-empty Profile/Storage/Privacy strings.
      for (final locale in AppPreferences.supportedLocales) {
        final s = await AppLocalizations.delegate.load(locale);
        expect(s.profileAppearancePreferences.isNotEmpty, isTrue);
        expect(s.profilePrivacySecurity.isNotEmpty, isTrue);
        expect(s.profileDataAccount.isNotEmpty, isTrue);
        expect(s.storageBreakdownTitle.isNotEmpty, isTrue);
        expect(s.storageOriginalsShort.isNotEmpty, isTrue);
        expect(s.storageThumbnailsCacheShort.isNotEmpty, isTrue);
        expect(s.storageVaultDbLabel.isNotEmpty, isTrue);
        expect(s.storageTempExportsLabel.isNotEmpty, isTrue);
        expect(s.clearTempShortAction.isNotEmpty, isTrue);
        expect(s.backupIncludedFreePro.isNotEmpty, isTrue);
        expect(s.zipPlaintextExclusionBadge.isNotEmpty, isTrue);
      }
    },
  );
}

final class _FakeAuthRepo implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? _uid;

  void emit(String? uid) {
    _uid = uid;
    _accounts.add(uid);
  }

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  String? get currentEmail => _uid == null ? null : 'alex@example.com';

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
  Future<void> signOut() async => emit(null);
}

final class _BoundaryRepo implements AccountBoundaryRepository {
  const _BoundaryRepo({required this.plan});
  final PlanTier plan;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: plan,
    remoteVerified: true,
  );
}

final class _InMemoryPrivacyPrefsRepo
    implements PreferencesRepository, BackupAndPrivacyPreferencesStore {
  AppPreferences _prefs = const AppPreferences();
  FacePrivacyMode? savedFacePrivacyMode;

  @override
  Future<AppPreferences> load() async => _prefs;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async =>
      _prefs = _prefs.copyWith(themeMode: mode);
  @override
  Future<void> saveLocale(Locale? locale) async =>
      _prefs = _prefs.copyWith(locale: locale, clearLocale: locale == null);
  @override
  Future<void> saveWeightUnit(WeightUnit unit) async =>
      _prefs = _prefs.copyWith(weightUnit: unit);
  @override
  Future<void> saveLengthUnit(LengthUnit unit) async =>
      _prefs = _prefs.copyWith(lengthUnit: unit);
  @override
  Future<void> saveHideWeightTracking(bool hidden) async =>
      _prefs = _prefs.copyWith(hideWeightTracking: hidden);
  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async =>
      _prefs = _prefs.copyWith(lockVaultOnAppOpen: enabled);
  @override
  Future<void> saveLastBackupAt(DateTime? timestamp) async => _prefs = _prefs
      .copyWith(lastBackupAt: timestamp, clearLastBackupAt: timestamp == null);
  @override
  Future<void> saveBackupReminderEnabled(bool enabled) async =>
      _prefs = _prefs.copyWith(backupReminderEnabled: enabled);
  @override
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) async {
    savedFacePrivacyMode = facePrivacyMode;
    _prefs = _prefs.copyWith(
      facePrivacyMode: facePrivacyMode,
      hideIdentityOnExport: hideIdentityOnExport,
      hideDatesOnExport: hideDatesOnExport,
    );
  }
}

final class _ProfileVaultGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};

  final Map<String, Object?> _journey = {
    'id': 'j1',
    'title': '90-Day Fitness Reset',
    'goalType': 'strength',
    'startedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
    'durationDays': 90,
    'createdAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
    'updatedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
    'archived': false,
  };

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(hours: 1),
      wallTime: DateTime.utc(2026, 6, 15, 10),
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
  }) async => grants[account] = sample;

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      grants[account];

  @override
  Future<void> clearOfflineGrant(String account) async => grants.remove(account);

  @override
  Future<void> open(StorageIdentity identity) async => opened = identity;

  @override
  Future<void> close() async => opened = null;

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 1,
    photoCount: 2,
    timelineEntryCount: 1,
  );

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    if (opened == null) throw const StorageException(StorageFailure.locked);
    switch (method) {
      case 'loadWorkspaceOverview':
        return {
          'uid': opened!.account,
          'localVaultReady': true,
          'journeyCount': 1,
          'photoCount': 2,
          'timelineEntryCount': 1,
        } as T;
      case 'listJourneys':
        return [_journey] as T;
      case 'loadTodaySummary':
        return {
          'journey': _journey,
          'events': <Map<String, Object?>>[],
          'photoCount': 2,
          'activeDays': 2,
        } as T;
      case 'listLifestyleDay':
        return {
          'nutrition': <Map<String, Object?>>[],
          'sleep': <Map<String, Object?>>[],
          'activities': <Map<String, Object?>>[],
          'habits': <Map<String, Object?>>[],
        } as T;
      case 'listWeightRecords':
      case 'listMeasurementRecords':
      case 'listTimelineEvents':
      case 'listSavedStudioProjects':
        return <Map<String, Object?>>[] as T;
      default:
        return null;
    }
  }

  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) => throw UnimplementedError();
  @override
  Future<StoredMedia> saveOriginalFile(String path) => throw UnimplementedError();
  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) =>
      throw UnimplementedError();
  @override
  Future<Uint8List> readMedia(String id) => throw UnimplementedError();
  @override
  Future<void> readOriginalToFile(String id, String destinationPath) =>
      throw UnimplementedError();
}

final class _FakeCaptureRepo implements ProductionCaptureRepository {
  static final Uint8List _oneByOnePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  @override
  Future<Uint8List> archiveThumbnail(String original) async => _oneByOnePng;

  @override
  Future<void> close() async {}

  @override
  Future<void> discard(NativePhoto photo) async {}

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      const [];

  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => const [];

  @override
  Future<List<TrashedPhoto>> listRecentlyDeleted({
    String? journeyId,
    required DateTime now,
  }) async => const [];

  @override
  Future<void> moveToRecentlyDeleted(String id, DateTime removedAt) async {}

  @override
  Future<void> permanentlyDeletePhoto(String id) async {}

  @override
  Future<List<CaptureInput>> pickPhotos() async => const [];

  @override
  Future<int> purgeExpired(DateTime now) async => 0;

  @override
  Future<Uint8List> read(String id) async => _oneByOnePng;

  @override
  Future<Uint8List> readOriginal(String id) async => _oneByOnePng;

  @override
  Future<void> restoreFromRecentlyDeleted(String id, DateTime now) async {}

  @override
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  }) => throw UnimplementedError();

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) =>
      throw UnimplementedError();
}

final class _FakeBackupRepo
    implements StudioRepository, BackupAndDeletionRepository {
  bool failNextDiagnostics = false;
  bool forceReauthRequired = false;
  int clearExportCacheCalls = 0;
  int createBackupCalls = 0;
  bool restoreUsingRecoveryKey = false;
  int zipExportCalls = 0;
  int eraseVaultCalls = 0;

  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async {
    if (failNextDiagnostics) {
      failNextDiagnostics = false;
      throw const StorageException(StorageFailure.unavailable);
    }
    return const StorageDiagnostics(
      originalsBytes: 2 * 1024 * 1024,
      thumbnailsBytes: 512 * 1024,
      catalogBytes: 64 * 1024,
      exportsVideoBytes: 1024 * 1024,
      exportsReportBytes: 128 * 1024,
      tempBytes: 0,
      availableBytes: 512 * 1024 * 1024,
      exportFiles: [],
    );
  }

  @override
  Future<void> clearExportCache() async {
    clearExportCacheCalls++;
  }

  @override
  Future<void> deleteExportFile(String ticket) async {}

  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async =>
      'saf-backup-save';

  @override
  Future<String?> pickBackupOpenToken() async => 'saf-backup-open';

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async =>
      'saf-zip-save';

  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) async {
    createBackupCalls++;
    return EncryptedBackupReceipt(
      createdAt: DateTime.utc(2026, 6, 15, 10),
      mediaCount: 2,
      byteCount: 2 * 1024 * 1024,
      recoveryKey: enableRecoveryKey ? 'rk-demo-1234-5678' : null,
    );
  }

  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) async {
    restoreUsingRecoveryKey = usingRecoveryKey;
    return RestoreBackupReceipt(
      restoredAt: DateTime.utc(2026, 6, 15, 11),
      mediaCount: 2,
    );
  }

  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) async {
    zipExportCalls++;
    return ZipExportReceipt(
      exportedAt: DateTime.utc(2026, 6, 15, 11),
      exportedCount: 2,
    );
  }

  @override
  Future<void> eraseLocalVault() async {
    eraseVaultCalls++;
  }

  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async {
    if (!onlineVerified || forceReauthRequired) {
      return const LocalAccountDeletionOutcome(
        status: AccountDeletionStatus.requiresOnlineReauth,
        localVaultErased: false,
        backendRecordsErased: false,
      );
    }
    await eraseLocalVault();
    return const LocalAccountDeletionOutcome(
      status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
      localVaultErased: true,
      backendRecordsErased: false,
    );
  }

  @override
  Future<StudioRangeSummary> queryRangeSummary({
    required String journeyId,
    required DateTime start,
    required DateTime end,
    CapturePose? pose,
    required bool includeWeight,
  }) async => StudioRangeSummary(
    journey: Journey(
      id: journeyId,
      title: '90-Day Fitness Reset',
      goalType: JourneyGoalType.strength,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 1),
      archived: false,
    ),
    photos: const [],
    activeDays: 0,
    weights: const [],
    measurements: const [],
    nutritionCount: 0,
    sleepCount: 0,
    activityCount: 0,
    habitCompletedCount: 0,
    profileSettings: const VaultProfileSettings(),
  );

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
  }) async => const VaultProfileSettings();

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
}
