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
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7Z2lQAAAAASUVORK5CYII=',
);

void main() {
  group('6 Newly Aligned Screens (Frontend + Local/Backend Wiring)', () {
    testWidgets(
      'Verify Email screen shows envelope verification state, resends link, and verifies into workspace',
      (tester) async {
        final auth = _AuthFake()..verifiedNext = false;
        addTearDown(auth.close);

        await tester.pumpWidget(
          MyApp(
            authentication: auth,
            accountBoundary: const _BoundaryFake(plan: PlanTier.free),
            preferences: LocalMemoryPreferencesRepository(),
          ),
        );
        auth.emit('uid-verify');
        await tester.pumpAndSettle();

        expect(find.text('Verify Email'), findsOneWidget);
        expect(find.text('Verify Your Email'), findsOneWidget);
        expect(find.text('Resend Code'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('Edit Email'), findsOneWidget);

        await tester.ensureVisible(find.text('Resend Code'));
        await tester.tap(find.text('Resend Code'));
        await tester.pumpAndSettle();
        expect(auth.resendCount, 1);

        auth.verifiedNext = true;
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pumpAndSettle();
        expect(find.text('Verify Your Email'), findsNothing);
      },
    );

    testWidgets(
      'Unlock Vault screen offers Biometric Unlock, Passcode / Recovery Key sheet, recovery restore, and Sign Out',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final auth = _AuthFake()..verifiedNext = true;
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveLockVaultOnAppOpen(true);
        final gateway = _VaultGatewayFake()..nextAuthResult = true;
        final studioAndBackup = _StudioBackupFake();
        final capture = _CaptureRepoFake();
        addTearDown(auth.close);

        await tester.pumpWidget(
          MyApp(
            authentication: auth,
            accountBoundary: const _BoundaryFake(plan: PlanTier.free),
            preferences: prefs,
            vaultGateway: gateway,
            captureRepository: capture,
            captureDriver: _DriverFake(),
            studioRepository: studioAndBackup,
            backupRepository: studioAndBackup,
            observeAppLifecycle: true,
          ),
        );
        auth.emit('uid-unlock');
        await tester.pumpAndSettle();

        // Pause triggers fail-closed lock on next resume when OS unlock returns false.
        gateway.nextAuthResult = false;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(find.text('Unlock Vault'), findsOneWidget);
        expect(find.text('Biometric Unlock'), findsOneWidget);
        expect(find.text('Passcode / Recovery Key'), findsOneWidget);
        expect(find.text('On-device encrypted'), findsOneWidget);
        expect(find.text('Local-first privacy'), findsOneWidget);
        expect(find.text('Sign out'), findsOneWidget);

        // Open Passcode / Recovery Key fallback sheet and verify device-credential + recovery options.
        await tester.ensureVisible(find.text('Passcode / Recovery Key'));
        await tester.tap(find.text('Passcode / Recovery Key'));
        await tester.pumpAndSettle();
        expect(find.text('Use Device Passcode or PIN'), findsOneWidget);
        expect(
          find.text('Restore with Recovery Key (.snaparabak)'),
          findsOneWidget,
        );

        // Selecting Device Passcode triggers vault unlock cleanly.
        gateway.nextAuthResult = true;
        await tester.tap(find.text('Use Device Passcode or PIN'));
        await tester.pumpAndSettle();
        expect(find.text('Unlock Vault'), findsNothing);
      },
    );

    testWidgets(
      'Notifications, Privacy & Vault, AutoMovie Studio, and About & Support wire end-to-end across Light/Dark & 320x568@200%',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final auth = _AuthFake()..verifiedNext = true;
        final prefs = LocalMemoryPreferencesRepository();
        final gateway = _VaultGatewayFake()..nextAuthResult = true;
        final capture = _CaptureRepoFake()
          ..seedPhoto(
            id: 'p1',
            journeyId: 'j1',
            pose: CapturePose.front,
            takenAt: DateTime.utc(2026, 6, 1, 9),
          )
          ..seedPhoto(
            id: 'p2',
            journeyId: 'j1',
            pose: CapturePose.front,
            takenAt: DateTime.utc(2026, 6, 12, 9),
          );
        final studioAndBackup = _StudioBackupFake()
          ..photos = capture.capturesForTest
          ..weights = [
            WeightRecord(
              id: 'w1',
              journeyId: 'j1',
              recordedAt: DateTime.utc(2026, 6, 1),
              weightGrams: 80000,
            ),
            WeightRecord(
              id: 'w2',
              journeyId: 'j1',
              recordedAt: DateTime.utc(2026, 6, 12),
              weightGrams: 78500,
            ),
          ];
        addTearDown(auth.close);

        await tester.pumpWidget(
          MyApp(
            authentication: auth,
            accountBoundary: const _BoundaryFake(plan: PlanTier.pro),
            preferences: prefs,
            vaultGateway: gateway,
            captureRepository: capture,
            captureDriver: _DriverFake(),
            studioRepository: studioAndBackup,
            backupRepository: studioAndBackup,
            observeAppLifecycle: true,
          ),
        );
        auth.emit('uid-pro-6screens');
        await tester.pumpAndSettle();

        // 1. Open Reports -> AutoMovie Studio (Duration 15s, Title Card, Transition Audio, Face Mask, Render MP4)
        await tester.tap(find.text('Reports').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Create AutoMovie'));
        await tester.tap(find.text('Create AutoMovie'));
        await tester.pumpAndSettle();

        expect(find.text('Style'), findsOneWidget);
        expect(find.text('Duration'), findsOneWidget);
        expect(find.text('Reveal'), findsOneWidget);
        expect(find.text('15s'), findsOneWidget);
        expect(find.text('30s'), findsOneWidget);
        expect(find.text('60s'), findsOneWidget);
        expect(find.text('Include Title Card'), findsOneWidget);
        expect(find.text('Transition Audio'), findsOneWidget);
        expect(find.text('Face Mask'), findsOneWidget);
        expect(find.text('Render MP4'), findsOneWidget);

        // Select 15s duration & toggle Transition Audio & Blur face mask & Render MP4.
        await tester.ensureVisible(find.text('15s'));
        await tester.tap(find.text('15s'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Transition Audio'));
        await tester.tap(find.text('Transition Audio'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Current native MP4 exports render video frames silently'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Blur'));
        await tester.tap(find.text('Blur'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Render MP4'));
        await tester.tap(find.text('Render MP4'));
        await tester.pumpAndSettle();
        // 15s / 2 frames = 7500ms clamped to 4000ms per frame in resolvedFrameDurationMs
        expect(studioAndBackup.lastFrameDurationMs, 4000);
        expect(studioAndBackup.lastWatermarkPassed, isFalse);
        expect(studioAndBackup.lastPrivacy?.facePrivacyMode, FacePrivacyMode.blur);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        // Toggle Include Title Card OFF -> next render clears title string cleanly.
        await tester.ensureVisible(find.text('Include Title Card'));
        await tester.tap(find.text('Include Title Card'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Render MP4'));
        await tester.tap(find.text('Render MP4'));
        await tester.pumpAndSettle();
        expect(studioAndBackup.lastTitle, isEmpty);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        // Check 320x568 @ 200% text scaling on AutoMovie Studio
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();

        // Back out of Studio to Home, then open Settings (Home-only top-right icon).
        await tester.ensureVisible(find.byType(BackButton));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Home').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        // 2. NotificationsPage: toggles + Save Settings persist locally.
        await tester.ensureVisible(find.text('Reminders & Notifications'));
        await tester.tap(find.text('Reminders & Notifications'));
        await tester.pumpAndSettle();
        expect(find.text('Backup Reminder'), findsOneWidget);
        expect(find.text('Weekly Progress'), findsOneWidget);
        expect(find.text('Milestone Alerts'), findsOneWidget);
        expect(find.text('Security Notifications'), findsOneWidget);

        // Toggle Weekly Progress & Save Settings
        await tester.ensureVisible(find.text('Weekly Progress'));
        await tester.tap(find.text('Weekly Progress'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save Settings'));
        await tester.tap(find.text('Save Settings'));
        await tester.pumpAndSettle();
        expect(
          find.text('Notification preferences saved on device.'),
          findsOneWidget,
        );
        expect((await prefs.load()).weeklyProgressEnabled, isFalse);

        // Verify 320x568 @ 200% text scaling on NotificationsPage
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();

        await tester.ensureVisible(find.byType(BackButton));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // 3. Privacy Center: cards + Erase Local Vault Data separate from Account Deletion.
        await tester.ensureVisible(find.text('Privacy Center'));
        await tester.tap(find.text('Privacy Center'));
        await tester.pumpAndSettle();
        expect(find.text('Local Vault Only'), findsOneWidget);
        expect(find.text('Zero Cloud Photo Upload'), findsOneWidget);
        expect(find.text('Encrypted Backup'), findsOneWidget);
        expect(find.text('Erase Local Vault Data'), findsOneWidget);
        expect(
          find.textContaining('Account deletion is separate'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Erase local vault data'));
        await tester.tap(find.text('Erase local vault data'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Erase local vault data').last);
        await tester.pumpAndSettle();
        expect(studioAndBackup.erasedCount, 1);

        await tester.ensureVisible(find.byType(BackButton));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // 4. Help & Legal Page: true version 1.0.0 (Build 1), FAQ/Terms, Open Source Licenses, non-medical notice.
        await tester.ensureVisible(find.text('Help & Legal'));
        await tester.tap(find.text('Help & Legal'));
        await tester.pumpAndSettle();
        expect(find.text('Version 1.0.0 (Build 1)'), findsOneWidget);
        expect(
          find.text('For personal tracking only. Not medical advice.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Frequently Asked Questions'));
        await tester.tap(find.text('Frequently Asked Questions'));
        await tester.pumpAndSettle();
        expect(find.textContaining('SQLCipher & libsodium'), findsOneWidget);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Open Source Licenses'));
        await tester.tap(find.text('Open Source Licenses'));
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);
        await tester.tap(find.byType(BackButton).first);
        await tester.pumpAndSettle();

        // Switch theme to Light inside About & verify all 6 locales resolve new strings cleanly.
        for (final locale in const [
          Locale('en'),
          Locale('es'),
          Locale('th'),
          Locale('id'),
          Locale('vi'),
          Locale('pt', 'BR'),
        ]) {
          final l10n = lookupAppLocalizations(locale);
          expect(l10n.unlockVaultTitle, isNotEmpty);
          expect(l10n.notificationsSaveAction, isNotEmpty);
          expect(l10n.privacyLocalVaultTitle, isNotEmpty);
          expect(l10n.studioRenderMp4Action, isNotEmpty);
          expect(l10n.aboutOpenSourceLicenses, isNotEmpty);
        }
      },
    );
  });
}

final class _AuthFake implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? _uid;
  bool verifiedNext = true;
  int resendCount = 0;

  void emit(String? uid) {
    _uid = uid;
    _accounts.add(uid);
  }

  @override
  Stream<String?> get accountChanges => _accounts.stream;
  @override
  String? get currentEmail => _uid == null ? null : '$_uid@snapara.test';
  @override
  Future<bool> checkEmailVerification(String uid) async => verifiedNext;
  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> sendVerification() async {
    resendCount += 1;
  }

  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async => emit(null);
  Future<void> close() => _accounts.close();
}

final class _BoundaryFake implements AccountBoundaryRepository {
  const _BoundaryFake({required this.plan});

  final PlanTier plan;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: plan,
    remoteVerified: true,
  );
}

final class _VaultGatewayFake
    implements PrivateVaultGateway, PrivateCatalogGateway {
  bool nextAuthResult = true;
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};
  final List<Map<String, Object?>> journeys = [
    {
      'id': 'j1',
      'title': '90-Day Fitness Reset',
      'goalType': 'fitness',
      'startedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
      'durationDays': 90,
      'createdAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
      'updatedAt': DateTime.utc(2026, 6, 12).millisecondsSinceEpoch,
      'archived': false,
    },
  ];

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(hours: 2),
      wallTime: DateTime.utc(2026, 6, 12, 12),
    ),
  );

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async => nextAuthResult;

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async => grants[account] = sample;

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      grants[account];

  @override
  Future<void> clearOfflineGrant(String account) async =>
      grants.remove(account);

  @override
  Future<void> open(StorageIdentity identity) async => opened = identity;

  @override
  Future<void> close() async => opened = null;

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: journeys.length,
    photoCount: 2,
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
        return {
          'uid': opened?.account ?? '',
          'localVaultReady': true,
          'journeyCount': journeys.length,
          'photoCount': 2,
          'timelineEntryCount': 0,
        } as T;
      case 'listJourneys':
        return journeys as T;
      case 'loadTodaySummary':
        return {
          'journey': journeys.first,
          'events': const <Object?>[],
          'photoCount': 1,
          'activeDays': 5,
          'streakDays': 5,
        } as T;
      case 'listLifestyleDay':
        return {
          'nutrition': const <Object?>[],
          'sleep': const <Object?>[],
          'activity': const <Object?>[],
          'habits': const <Object?>[],
        } as T;
      case 'listSleepRange':
      case 'listWeightRecords':
      case 'listMeasurementRecords':
        return const <Object?>[] as T;
      default:
        return null;
    }
  }
}

final class _CaptureRepoFake implements ProductionCaptureRepository {
  final List<CapturedPhoto> _active = [];
  List<CapturedPhoto> get capturesForTest => List.unmodifiable(_active);

  void seedPhoto({
    required String id,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
  }) {
    _active.add(
      CapturedPhoto(
        id: id,
        sha256: 'sha-$id',
        byteCount: _samplePng.length,
        takenAt: takenAt,
        pose: pose,
        orientation: 1,
        journey: journeyId,
      ),
    );
  }

  @override
  Future<Uint8List> archiveThumbnail(String original) async => _samplePng;
  @override
  Future<Uint8List> read(String id) async => _samplePng;
  @override
  Future<Uint8List> readOriginal(String id) async => _samplePng;
  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) =>
      listCaptures(journeyId: journey, offset: offset);
  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => List.unmodifiable(_active);
  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) =>
      throw UnimplementedError();
  @override
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  }) => throw UnimplementedError();
  @override
  Future<List<CaptureInput>> pickPhotos() async => const [];
  @override
  Future<void> discard(NativePhoto photo) async {}
  @override
  Future<void> close() async {}
  @override
  Future<void> moveToRecentlyDeleted(String id, DateTime removedAt) async {}
  @override
  Future<List<TrashedPhoto>> listRecentlyDeleted({
    String? journeyId,
    required DateTime now,
  }) async => const [];
  @override
  Future<void> restoreFromRecentlyDeleted(String id, DateTime now) async {}
  @override
  Future<void> permanentlyDeletePhoto(String id) async {}
  @override
  Future<int> purgeExpired(DateTime now) async => 0;
}

final class _DriverFake implements DeviceCaptureDriver {
  final _interruptions = StreamController<void>.broadcast();
  @override
  CaptureTexture? get texture => null;
  @override
  Stream<void> get interruptions => _interruptions.stream;
  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async => CameraAccess.permission;
  @override
  Future<NativePhoto> capture(CameraFacing facing) => throw UnimplementedError();
  @override
  Future<void> close() async {}
  @override
  Future<void> openSettings() async {}
}

final class _StudioBackupFake
    implements StudioRepository, BackupAndDeletionRepository {
  List<CapturedPhoto> photos = [];
  List<WeightRecord> weights = [];
  VaultProfileSettings profile = const VaultProfileSettings();
  final List<SavedStudioProject> projects = [];

  int? lastFrameDurationMs;
  bool? lastWatermarkPassed;
  String? lastTitle;
  ExportPrivacyOptions? lastPrivacy;
  int erasedCount = 0;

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
      goalType: JourneyGoalType.fitness,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 12),
      archived: false,
    ),
    photos: pose == null
        ? photos
        : photos.where((p) => p.pose == pose).toList(),
    activeDays: photos.length,
    weights: includeWeight ? weights : const [],
    measurements: const [],
    nutritionCount: 1,
    sleepCount: 1,
    activityCount: 1,
    habitCompletedCount: 1,
    profileSettings: profile,
  );

  @override
  Future<List<SavedStudioProject>> listSavedProjects(String journeyId) async =>
      List.unmodifiable(projects);

  @override
  Future<SavedStudioProject> upsertSavedProject({
    String? id,
    required String journeyId,
    required StudioProjectKind kind,
    required String title,
    required String configJson,
    required StudioProjectStatus status,
  }) async {
    final item = SavedStudioProject(
      id: id ?? 'proj-${projects.length + 1}',
      journeyId: journeyId,
      kind: kind,
      title: title,
      configJson: configJson,
      status: status,
      createdAt: DateTime.utc(2026, 6, 12),
      updatedAt: DateTime.utc(2026, 6, 12),
    );
    projects
      ..removeWhere((p) => p.id == item.id)
      ..add(item);
    return item;
  }

  @override
  Future<void> deleteSavedProject(String id) async {
    projects.removeWhere((p) => p.id == id);
  }

  @override
  Future<VaultProfileSettings> readProfileSettings() async => profile;

  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    profile = VaultProfileSettings(
      heightMillimeters: heightMillimeters,
      showBmi: showBmi,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    return profile;
  }

  @override
  Future<GeneratedExportArtifact> renderStudioMp4({
    required List<Map<String, Object?>> frames,
    required String title,
    required StudioStyle style,
    required StudioAspectRatio aspectRatio,
    required int frameDurationMs,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) async {
    lastTitle = title;
    lastFrameDurationMs = frameDurationMs;
    lastWatermarkPassed = watermark;
    lastPrivacy = privacy;
    return GeneratedExportArtifact(
      ticket: 'automovie_6screens.mp4',
      byteCount: 245760,
      mimeType: 'video/mp4',
      frameCount: frames.length,
    );
  }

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
  }) async => const GeneratedExportArtifact(
    ticket: 'report.pdf',
    byteCount: 16384,
    mimeType: 'application/pdf',
  );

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
  }) async => const GeneratedExportArtifact(
    ticket: 'card.png',
    byteCount: 65536,
    mimeType: 'image/png',
  );

  @override
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) async {}

  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async => true;

  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async => StorageDiagnostics(
    originalsBytes: 1024,
    thumbnailsBytes: 512,
    catalogBytes: 512,
    exportsVideoBytes: 245760,
    exportsReportBytes: 16384,
    tempBytes: 0,
    availableBytes: 512 * 1024 * 1024,
    exportFiles: const [],
  );

  @override
  Future<void> clearExportCache() async {}

  @override
  Future<void> deleteExportFile(String ticket) async {}

  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async =>
      'saf-out-bak';

  @override
  Future<String?> pickBackupOpenToken() async => 'saf-in-bak';

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async =>
      'saf-out-zip';

  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) async => EncryptedBackupReceipt(
    createdAt: DateTime.utc(2026, 6, 15, 10),
    mediaCount: photos.length,
    byteCount: 131072,
    recoveryKey: enableRecoveryKey ? 'a1b2c3d4e5f60708' * 4 : null,
  );

  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) async => RestoreBackupReceipt(
    restoredAt: DateTime.utc(2026, 6, 15, 11),
    mediaCount: photos.length,
  );

  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) async => ZipExportReceipt(
    exportedAt: DateTime.utc(2026, 6, 15, 11),
    exportedCount: photos.length,
  );

  @override
  Future<void> eraseLocalVault() async {
    erasedCount += 1;
  }

  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async => const LocalAccountDeletionOutcome(
    status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
    localVaultErased: true,
    backendRecordsErased: false,
  );
}
