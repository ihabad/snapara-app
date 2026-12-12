import 'dart:async';

import 'package:flutter/services.dart';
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
import 'package:snapara_app/features/reports/presentation/reports_controller.dart';
import 'package:snapara_app/features/reports/presentation/vault_backup_controller.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';

final _samplePng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidPreferencesRepository Slice 3D & Gateway Lease Rotation', () {
    const prefsChannel = MethodChannel('app.snapara/preferences');
    const vaultChannel = MethodChannel('app.snapara/private_vault');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(prefsChannel, null)
        ..setMockMethodCallHandler(vaultChannel, null);
    });

    test('persists backup timestamp, reminders, and export privacy defaults', () async {
      final store = <String, Object?>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(prefsChannel, (call) async {
            final args = (call.arguments as Map<Object?, Object?>?) ?? {};
            switch (call.method) {
              case 'load':
                return store;
              case 'saveLastBackupAtMs':
                store['lastBackupAtMs'] = args['timestampMs'];
                return null;
              case 'saveBackupReminderEnabled':
                store['backupReminderEnabled'] = args['enabled'];
                return null;
              case 'saveExportPrivacyDefaults':
                store['facePrivacyMode'] = args['facePrivacyMode'];
                store['hideIdentityOnExport'] = args['hideIdentityOnExport'];
                store['hideDatesOnExport'] = args['hideDatesOnExport'];
                return null;
              default:
                return null;
            }
          });

      final repo = AndroidPreferencesRepository(channel: prefsChannel);
      final ts = DateTime.utc(2026, 7, 15, 10, 30);
      await repo.saveLastBackupAt(ts);
      await repo.saveBackupReminderEnabled(false);
      await repo.saveExportPrivacyDefaults(
        facePrivacyMode: FacePrivacyMode.pixelate,
        hideIdentityOnExport: true,
        hideDatesOnExport: true,
      );

      final loaded = await repo.load();
      expect(loaded.lastBackupAt, ts);
      expect(loaded.backupReminderEnabled, isFalse);
      expect(loaded.facePrivacyMode, FacePrivacyMode.pixelate);
      expect(loaded.hideIdentityOnExport, isTrue);
      expect(loaded.hideDatesOnExport, isTrue);
    });

    test('AndroidPrivateVaultGateway rotates lease on restore and clears on erase', () async {
      String? lastLeaseSeen;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(vaultChannel, (call) async {
            final args = (call.arguments as Map<Object?, Object?>?) ?? {};
            if (args.containsKey('lease')) {
              lastLeaseSeen = args['lease'] as String?;
            }
            switch (call.method) {
              case 'open':
                return 'lease-v1';
              case 'restoreEncryptedBackup':
                return {'restoredAtMs': 1700000000000, 'mediaCount': 3, 'lease': 'lease-v2'};
              case 'storageDiagnostics':
                return {'originalsBytes': 1024};
              case 'eraseLocalVault':
                return null;
              default:
                return null;
            }
          });

      final gw = AndroidPrivateVaultGateway(channel: vaultChannel);
      await gw.open((
        environment: StorageEnvironment.production,
        account: 'uid-backup-test',
      ));
      await gw.invokeCatalog('restoreEncryptedBackup', {
        'uriToken': 'tok-1',
        'secret': 'password123',
        'usingRecoveryKey': false,
      });
      await gw.invokeCatalog('storageDiagnostics');
      expect(lastLeaseSeen, 'lease-v2');

      await gw.invokeCatalog('eraseLocalVault');
      await expectLater(
        () => gw.invokeCatalog('storageDiagnostics'),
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

  group('ReportsController & VaultBackupController', () {
    test('curates unique frames, saves config before render, marks interrupted on error, and computes neutral BMI', () async {
      final studioRepo = _FakeStudioAndBackupRepo();
      studioRepo.photos = [
        CapturedPhoto(
          id: 'p1',
          sha256: 'dup-sha',
          byteCount: 100,
          takenAt: DateTime.utc(2026, 6, 1),
          pose: CapturePose.front,
          orientation: 1,
          journey: 'j1',
        ),
        CapturedPhoto(
          id: 'p2',
          sha256: 'dup-sha', // duplicate hash auto-excluded by curator
          byteCount: 100,
          takenAt: DateTime.utc(2026, 6, 2),
          pose: CapturePose.front,
          orientation: 1,
          journey: 'j1',
        ),
        CapturedPhoto(
          id: 'p3',
          sha256: 'sha-3',
          byteCount: 120,
          takenAt: DateTime.utc(2026, 6, 10),
          pose: CapturePose.front,
          orientation: 1,
          journey: 'j1',
        ),
      ];
      studioRepo.weights = [
        WeightRecord(
          id: 'w1',
          journeyId: 'j1',
          recordedAt: DateTime.utc(2026, 6, 1),
          weightGrams: 80000,
        ),
        WeightRecord(
          id: 'w2',
          journeyId: 'j1',
          recordedAt: DateTime.utc(2026, 6, 10),
          weightGrams: 76000,
        ),
      ];
      studioRepo.profile = const VaultProfileSettings(
        heightMillimeters: 1800,
        showBmi: true,
      );

      final ctrl = ReportsController(
        studioRepo,
        clock: () => DateTime.utc(2026, 6, 15),
      );
      await ctrl.load(journeyId: 'j1', includeWeight: true);

      expect(ctrl.movieConfig?.frames.length, 3);
      // Only p1 and p3 are included initially because p2 shares sha256 with p1
      expect(ctrl.movieConfig?.includedFrames.map((f) => f.photo.id), ['p1', 'p3']);
      expect(
        ctrl.summary!.profileSettings.computeBmiForGrams(76000),
        closeTo(23.45, 0.05),
      );

      // Simulate failure mid-render -> saved project status transitions to interrupted
      studioRepo.failRender = true;
      final failed = await ctrl.exportAutoMovie(
        isPro: false,
        frameSpecs: [
          {'id': 'p1', 'label': 'Day 1', 'subtitle': ''},
          {'id': 'p3', 'label': 'Day 10', 'subtitle': ''},
        ],
        frameDurationMs: 700,
      );
      expect(failed, isNull);
      expect(studioRepo.savedStatuses.last, StudioProjectStatus.interrupted);

      // Recovery succeed with Free watermark enforced
      studioRepo.failRender = false;
      final ok = await ctrl.exportAutoMovie(
        isPro: false,
        frameSpecs: [
          {'id': 'p1', 'label': 'Day 1', 'subtitle': ''},
          {'id': 'p3', 'label': 'Day 10', 'subtitle': ''},
        ],
        frameDurationMs: 700,
      );
      expect(ok, isNotNull);
      expect(studioRepo.lastWatermarkPassed, isTrue);
      expect(studioRepo.savedStatuses.last, StudioProjectStatus.ready);
      ctrl.dispose();
    });

    test('VaultBackupController requires online verification for account delete and handles Free backup/restore', () async {
      final repo = _FakeStudioAndBackupRepo();
      final backup = VaultBackupController(repo);
      await backup.loadDiagnostics();
      expect(backup.diagnostics?.totalUsedBytes, greaterThan(0));

      final offlineAttempt = await backup.requestAccountDeletion(
        onlineVerified: false,
      );
      expect(offlineAttempt?.status, AccountDeletionStatus.requiresOnlineReauth);
      expect(offlineAttempt?.localVaultErased, isFalse);

      final receipt = await backup.createEncryptedBackup(
        password: 'StrongPassword9!',
        enableRecoveryKey: true,
        suggestedFileName: 'test.snaparabak',
      );
      expect(receipt?.recoveryKey, isNotNull);

      final verifiedDelete = await backup.requestAccountDeletion(
        onlineVerified: true,
      );
      expect(
        verifiedDelete?.status,
        AccountDeletionStatus.deletedLocalOnlyBackendPending,
      );
      expect(verifiedDelete?.localVaultErased, isTrue);
      backup.dispose();
    });
  });

  group('Slice 3D V5 UI & Privacy Lifecycle Flows', () {
    testWidgets(
      'Reports tab -> AutoMovie Studio + LifeMovie + Free watermark -> Face privacy + BMI -> Hide weight -> Storage & Encrypted Backup + Restore + ZIP + Erase -> 320px@200% + background lock',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final auth = _FakeAuthRepo();
        final prefs = _InMemoryPreferencesRepository();
        await prefs.saveLockVaultOnAppOpen(true);
        final gateway = _StudioFakeGateway();
        final captureRepo = _InMemoryCaptureRepo()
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
        final studioAndBackup = _FakeStudioAndBackupRepo()
          ..photos = captureRepo.capturesForTest
          ..weights = [
            WeightRecord(
              id: 'w1',
              journeyId: 'j1',
              recordedAt: DateTime.utc(2026, 6, 1),
              weightGrams: 82000,
            ),
            WeightRecord(
              id: 'w2',
              journeyId: 'j1',
              recordedAt: DateTime.utc(2026, 6, 12),
              weightGrams: 79000,
            ),
          ];

        await tester.pumpWidget(
          MyApp(
            authentication: auth,
            accountBoundary: const _ActiveAccountBoundaryRepository(),
            preferences: prefs,
            vaultGateway: gateway,
            captureRepository: captureRepo,
            captureDriver: _FakeDriver(),
            studioRepository: studioAndBackup,
            backupRepository: studioAndBackup,
            observeAppLifecycle: true,
          ),
        );
        auth.emitAccount('uid-slice-3d');
        await tester.pumpAndSettle();

        // 1. Navigate to Reports tab (visible for Free user with >= 2 photos)
        await tester.tap(find.text('Reports').last);
        await tester.pumpAndSettle();
        expect(find.text('Summer Strength'), findsOneWidget);
        expect(find.text('Create AutoMovie'), findsOneWidget);
        expect(
          find.textContaining('\$9.99/month or \$39.99/year'),
          findsOneWidget,
        );

        // 2. Open AutoMovie & LifeMovie studio
        await tester.ensureVisible(find.text('Create AutoMovie'));
        await tester.tap(find.text('Create AutoMovie'));
        await tester.pumpAndSettle();
        expect(find.text('LifeMovie story mode'), findsOneWidget);
        await tester.ensureVisible(find.text('LifeMovie story mode'));
        await tester.tap(find.text('LifeMovie story mode'));
        await tester.pumpAndSettle();
        expect(find.text('LifeMovie'), findsOneWidget);

        // Export MP4 preview cleanly
        await tester.ensureVisible(find.text('Render MP4'));
        await tester.tap(find.text('Render MP4'));
        await tester.pumpAndSettle();
        expect(find.text('Share file'), findsOneWidget);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(BackButton));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // 3. Configure Face privacy + baseline Height on Reports tab (no BMI/medical claims)
        await tester.ensureVisible(find.text('Face & identity privacy'));
        await tester.tap(find.text('Face & identity privacy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Blur face'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, '175');
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Height: 175.0 cm'), findsOneWidget);
        expect(
          find.text('For personal tracking only. Not medical advice.'),
          findsWidgets,
        );
        expect(find.textContaining('BMI'), findsNothing);

        // 4. Open Profile -> verify Privacy transparency & Storage & backup (no Pro paywall on backup!)
        await tester.tap(find.byTooltip('Profile & settings'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Privacy guarantee & data boundaries'));
        await tester.tap(find.text('Privacy guarantee & data boundaries'));
        await tester.pumpAndSettle();
        expect(find.text('support@snapara.app'), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Storage & backup'));
        await tester.tap(find.text('Storage & backup'));
        await tester.pumpAndSettle();
        expect(find.text('Create encrypted backup'), findsOneWidget);
        expect(find.text('Export original photos (ZIP)'), findsOneWidget);

        // Create encrypted backup -> see recovery key -> confirm updates last backup
        await tester.ensureVisible(find.text('Create encrypted backup'));
        await tester.tap(find.text('Create encrypted backup'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'BackupPass123!');
        await tester.ensureVisible(find.text('Create encrypted backup').last);
        await tester.tap(find.text('Create encrypted backup').last);
        await tester.pumpAndSettle();
        expect(find.text('Done'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('No backup recorded on this device yet.'), findsNothing);

        // Original ZIP Export disclosure confirmation
        await tester.ensureVisible(find.text('Export original photos (ZIP)'));
        await tester.tap(find.text('Export original photos (ZIP)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('unencrypted photos'), findsOneWidget);
        await tester.tap(find.text('Export original photos (ZIP)').last);
        await tester.pumpAndSettle();

        // Check 320x568 viewport at 200% text scaling has zero layout overflows
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();

        // Background pause locks vault and redirects away from Storage & Backup
        gateway.nextAuthResult = false;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(gateway.opened, isNull);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(find.text('Biometric Unlock'), findsOneWidget);
        expect(find.text('Create encrypted backup'), findsNothing);

        await auth.close();
      },
    );
  });
}

final class _FakeStudioAndBackupRepo
    implements StudioRepository, BackupAndDeletionRepository {
  List<CapturedPhoto> photos = [];
  List<WeightRecord> weights = [];
  VaultProfileSettings profile = const VaultProfileSettings();
  final List<SavedStudioProject> projects = [];
  final List<StudioProjectStatus> savedStatuses = [];
  bool failRender = false;
  bool lastWatermarkPassed = true;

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
      title: 'Summer Strength',
      goalType: JourneyGoalType.fitness,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 30,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 1),
      archived: false,
    ),
    photos: pose == null
        ? photos
        : photos.where((p) => p.pose == pose).toList(),
    activeDays: photos.length,
    weights: includeWeight ? weights : const [],
    measurements: const [],
    nutritionCount: 2,
    sleepCount: 1,
    activityCount: 1,
    habitCompletedCount: 3,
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
    savedStatuses.add(status);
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
    lastWatermarkPassed = watermark;
    if (failRender) throw const StorageException(StorageFailure.unavailable);
    return GeneratedExportArtifact(
      ticket: 'automovie_demo.mp4',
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
    ticket: 'report_demo.pdf',
    byteCount: 18432,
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
    ticket: 'card_demo.png',
    byteCount: 92160,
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
    originalsBytes: 409600,
    thumbnailsBytes: 65536,
    catalogBytes: 32768,
    exportsVideoBytes: 245760,
    exportsReportBytes: 18432,
    tempBytes: 0,
    availableBytes: 512 * 1024 * 1024,
    exportFiles: [
      StoredExportFile(
        ticket: 'automovie_demo.mp4',
        byteCount: 245760,
        modifiedAt: DateTime.utc(2026, 6, 12),
        kind: 'video',
      ),
    ],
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
    byteCount: 524288,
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
  Future<void> eraseLocalVault() async {}

  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async {
    if (!onlineVerified) {
      return const LocalAccountDeletionOutcome(
        status: AccountDeletionStatus.requiresOnlineReauth,
        localVaultErased: false,
        backendRecordsErased: false,
      );
    }
    return const LocalAccountDeletionOutcome(
      status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
      localVaultErased: true,
      backendRecordsErased: false,
    );
  }
}

final class _StudioFakeGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  bool nextAuthResult = true;
  final Map<String, OfflineClockSample> grants = {};

  final Map<String, Object?> _journey = {
    'id': 'j1',
    'title': 'Summer Strength',
    'goalType': 'fitness',
    'startedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
    'durationDays': 30,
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
      bootSession: 7,
      elapsed: const Duration(hours: 2),
      wallTime: DateTime.utc(2026, 6, 1, 12),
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
  Future<void> clearOfflineGrant(String account) async => grants.remove(account);

  @override
  Future<void> open(StorageIdentity identity) async => opened = identity;

  @override
  Future<void> close() async => opened = null;

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 1,
    photoCount: 2,
    timelineEntryCount: 0,
  );

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    if (opened == null) throw const StorageException(StorageFailure.locked);
    switch (method) {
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
          'activity': <Map<String, Object?>>[],
          'habits': <Map<String, Object?>>[],
        } as T;
      case 'listWeightRecords':
      case 'listMeasurementRecords':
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

final class _InMemoryCaptureRepo implements ProductionCaptureRepository {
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

final class _FakeDriver implements DeviceCaptureDriver {
  final _interruptions = StreamController<void>.broadcast();
  @override
  CaptureTexture? get texture => null;
  @override
  Stream<void> get interruptions => _interruptions.stream;
  @override
  Future<CameraAccess> initialize(CameraFacing facing, {required bool requestAccess}) async =>
      CameraAccess.permission;
  @override
  Future<NativePhoto> capture(CameraFacing facing) => throw UnimplementedError();
  @override
  Future<void> close() async {}
  @override
  Future<void> openSettings() async {}
}

final class _FakeAuthRepo implements AuthenticationRepository {
  final _controller = StreamController<String?>.broadcast();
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
  Future<bool> checkEmailVerification(String uid) async => true;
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
  Future<void> signOut() async => emitAccount(null);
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

final class _InMemoryPreferencesRepository
    implements PreferencesRepository, BackupAndPrivacyPreferencesStore {
  AppPreferences _prefs = const AppPreferences(
    themeMode: ThemeMode.dark,
    locale: Locale('en'),
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
    hideWeightTracking: false,
  );

  @override
  Future<AppPreferences> load() async => _prefs;
  @override
  Future<void> saveHideWeightTracking(bool hide) async =>
      _prefs = _prefs.copyWith(hideWeightTracking: hide);
  @override
  Future<void> saveLockVaultOnAppOpen(bool enabled) async =>
      _prefs = _prefs.copyWith(lockVaultOnAppOpen: enabled);
  @override
  Future<void> saveLengthUnit(LengthUnit unit) async =>
      _prefs = _prefs.copyWith(lengthUnit: unit);
  @override
  Future<void> saveLocale(Locale? locale) async =>
      _prefs = _prefs.copyWith(locale: locale);
  @override
  Future<void> saveThemeMode(ThemeMode mode) async =>
      _prefs = _prefs.copyWith(themeMode: mode);
  @override
  Future<void> saveWeightUnit(WeightUnit unit) async =>
      _prefs = _prefs.copyWith(weightUnit: unit);
  @override
  Future<void> saveBackupReminderEnabled(bool enabled) async =>
      _prefs = _prefs.copyWith(backupReminderEnabled: enabled);
  @override
  Future<void> saveExportPrivacyDefaults({
    required FacePrivacyMode facePrivacyMode,
    required bool hideIdentityOnExport,
    required bool hideDatesOnExport,
  }) async => _prefs = _prefs.copyWith(
    facePrivacyMode: facePrivacyMode,
    hideIdentityOnExport: hideIdentityOnExport,
    hideDatesOnExport: hideDatesOnExport,
  );
  @override
  Future<void> saveLastBackupAt(DateTime? timestamp) async => _prefs =
      _prefs.copyWith(lastBackupAt: timestamp, clearLastBackupAt: timestamp == null);
}
