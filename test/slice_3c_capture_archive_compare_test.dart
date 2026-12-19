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
import 'package:snapara_app/features/capture/presentation/production_camera_page.dart';
import 'package:snapara_app/features/capture/presentation/production_capture_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/private_storage/presentation/private_vault_session_controller.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';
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

  group('VaultCaptureRepository & ProductionCameraDriver', () {
    const mediaChannel = MethodChannel('app.snapara/vault_media');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(mediaChannel, null);
    });

    test(
      'ProductionCameraDriver initializes texture, captures, and closes',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(mediaChannel, (call) async {
              calls.add(call.method);
              switch (call.method) {
                case 'requestPermission':
                  return 'ready';
                case 'openCamera':
                  return {
                    'id': 42,
                    'width': 1080,
                    'height': 1440,
                    'rotation': 0,
                    'mirror': false,
                  };
                case 'takePhoto':
                  return {
                    'ticket': 'cap-1',
                    'path': '/private/staging/cap-1.jpg',
                    'sha256': 'sha-cap-1',
                    'preview': _samplePng,
                    'width': 1080,
                    'height': 1440,
                    'orientation': 1,
                  };
                case 'closeCamera':
                  return null;
                default:
                  return null;
              }
            });

        final driver = ProductionCameraDriver(channel: mediaChannel);
        final access = await driver.initialize(
          CameraFacing.rear,
          requestAccess: true,
        );
        expect(access, CameraAccess.ready);
        expect(driver.texture?.id, 42);

        final shot = await driver.capture(CameraFacing.rear);
        expect(shot.ticket, 'cap-1');
        expect(shot.sha256, 'sha-cap-1');

        await driver.close();
        expect(driver.texture, isNull);
        expect(calls, ['requestPermission', 'openCamera', 'takePhoto', 'closeCamera']);
      },
    );

    test(
      'VaultCaptureRepository verifies sha256 integrity on saveCaptured',
      () async {
        final gateway = _CaptureFakeGateway();
        await gateway.open((
          environment: StorageEnvironment.production,
          account: 'uid-1',
        ));
        final repo = VaultCaptureRepository(gateway, mediaChannel: mediaChannel);

        final photo = NativePhoto(
          ticket: 't1',
          path: '/private/staging/good.jpg',
          sha256: 'hash-good',
          preview: _samplePng,
          width: 1,
          height: 1,
          orientation: 1,
        );
        final alignment = PhotoAlignment.estimate(
          (
            (position: const Offset(.35, .20), confidence: .95),
            (position: const Offset(.65, .80), confidence: .95),
          ),
          (
            (position: const Offset(.36, .21), confidence: .95),
            (position: const Offset(.66, .81), confidence: .95),
          ),
        );
        final saved = await repo.saveCaptured(
          photo: photo,
          journeyId: 'j1',
          pose: CapturePose.front,
          takenAt: DateTime.utc(2026, 7, 1, 9),
          alignment: alignment,
        );
        expect(saved.sha256, 'hash-good');

        gateway.forceHashMismatch = true;
        await expectLater(
          () => repo.saveCaptured(
            photo: photo,
            journeyId: 'j1',
            pose: CapturePose.front,
            takenAt: DateTime.utc(2026, 7, 2, 9),
          ),
          throwsA(
            isA<StorageException>().having(
              (e) => e.failure,
              'failure',
              StorageFailure.integrity,
            ),
          ),
        );
      },
    );

    test(
      'pickPhotos wraps per-item staging failures in UnavailablePick',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(mediaChannel, (call) async {
              if (call.method == 'pickPhotos') return ['tok-ok', 'tok-bad'];
              if (call.method == 'stagePickedPhoto') {
                final args = call.arguments as Map<Object?, Object?>;
                if (args['token'] == 'tok-ok') {
                  return {
                    'ticket': 'pick-1',
                    'path': '/private/staging/pick-1.jpg',
                    'sha256': 'hash-pick-1',
                    'preview': _samplePng,
                    'width': 1,
                    'height': 1,
                    'orientation': 1,
                    'exifDate': '2026:06:15 08:30:00',
                    'suggestedTakenAtMs':
                        DateTime.utc(2026, 6, 15, 8, 30).millisecondsSinceEpoch,
                  };
                }
                throw PlatformException(code: 'INVALID_MEDIA');
              }
              return null;
            });

        final gateway = _CaptureFakeGateway();
        final repo = VaultCaptureRepository(gateway, mediaChannel: mediaChannel);
        final picks = await repo.pickPhotos();
        expect(picks.length, 2);
        expect(picks[0], isA<NativePhoto>());
        expect((picks[0] as NativePhoto).exifDate, '2026:06:15 08:30:00');
        expect(picks[1], isA<UnavailablePick>());
      },
    );
  });

  group('ProductionCaptureController', () {
    test(
      'paginates, caches & clears thumbnails, caps compareIds at 4, and manages 30-day trash',
      () async {
        var now = DateTime.utc(2026, 7, 10, 12);
        final repo = _InMemoryCaptureRepository();
        for (var i = 0; i < 18; i++) {
          repo.seedPhoto(
            id: 'p$i',
            journeyId: 'j1',
            pose: i.isEven ? CapturePose.front : CapturePose.left,
            takenAt: DateTime.utc(2026, 6, 1).add(Duration(days: i)),
          );
        }

        final controller = ProductionCaptureController(repo, clock: () => now);
        await controller.loadForJourney('j1');
        expect(controller.captures.length, 16);
        expect(controller.hasMore, isTrue);

        await controller.loadMore();
        expect(controller.captures.length, 18);
        expect(controller.hasMore, isFalse);

        // Concurrent ensureThumbnail calls dedupe and cache in memory
        final f1 = controller.ensureThumbnail('p0');
        final f2 = controller.ensureThumbnail('p0');
        expect((await Future.wait([f1, f2])).first, isNotNull);
        expect(repo.thumbReadCount, 1);
        expect(controller.cachedThumbnail('p0'), isNotNull);

        // Compare caps at 4 IDs
        for (final id in ['p0', 'p1', 'p2', 'p3', 'p4']) {
          controller.toggleCompareSelection(id);
        }
        expect(controller.compareIds, ['p0', 'p1', 'p2', 'p3']);

        // Soft delete moves to 30-day Recently Deleted
        expect(await controller.moveToRecentlyDeleted('p0'), isTrue);
        expect(controller.captures.any((p) => p.id == 'p0'), isFalse);
        expect(controller.trashed.length, 1);
        expect(controller.trashed.first.daysRemainingAt(now), 30);

        // Advance 5 days and restore, then load page 2 since p0 is the oldest seeded item
        now = now.add(const Duration(days: 5));
        await controller.loadTrash(journeyId: 'j1');
        expect(controller.trashed.first.daysRemainingAt(now), 25);
        expect(await controller.restoreFromRecentlyDeleted('p0'), isTrue);
        expect(controller.trashed, isEmpty);
        await controller.loadMore();
        expect(controller.captures.any((p) => p.id == 'p0'), isTrue);

        // Soft delete then advance 31 days -> auto-purged on loadTrash
        await controller.moveToRecentlyDeleted('p1');
        now = now.add(const Duration(days: 31));
        await controller.loadTrash(journeyId: 'j1');
        expect(controller.trashed, isEmpty);
        expect(controller.captures.any((p) => p.id == 'p1'), isFalse);

        // clear() wipes cached thumbnails and capture state
        controller.clear();
        expect(controller.cachedThumbnail('p0'), isNull);
        expect(controller.captures, isEmpty);
        controller.dispose();
      },
    );
  });

  group('Slice 3C V5 UI & Privacy Lifecycle Flows', () {
    testWidgets(
      'Capture -> Camera save -> Magic Import -> Archive Trash/Restore -> Compare & 320px@200% + background lock clear',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final auth = _FakeAuthRepo();
        final prefs = _InMemoryPreferencesRepository();
        await prefs.saveLockVaultOnAppOpen(true);
        final gateway = _CaptureFakeGateway();
        final repo = _InMemoryCaptureRepository(
          onSavedPhoto: () => gateway.bumpPhotos(),
        );
        repo.seedPhoto(
          id: 'seed-1',
          journeyId: 'j1',
          pose: CapturePose.front,
          takenAt: DateTime.utc(2026, 6, 1, 9),
        );
        repo.seedPhoto(
          id: 'seed-2',
          journeyId: 'j1',
          pose: CapturePose.front,
          takenAt: DateTime.utc(2026, 6, 10, 9),
        );
        final driver = _FakeCaptureDriver();

        await tester.pumpWidget(
          MyApp(
            authentication: auth,
            accountBoundary: const _ActiveAccountBoundaryRepository(),
            preferences: prefs,
            vaultGateway: gateway,
            captureRepository: repo,
            captureDriver: driver,
            observeAppLifecycle: true,
          ),
        );
        auth.emitAccount('uid-slice-3c');
        await tester.pumpAndSettle();

        // Switch to Smart Camera tab
        await tester.tap(find.text('Smart Camera').last);
        await tester.pumpAndSettle();
        expect(find.text('Open viewfinder'), findsOneWidget);
        expect(find.text('Magic Import'), findsOneWidget);
        expect(find.text('Photo library'), findsWidgets);

        // 1. Open Smart Camera, grant access, shoot, toggle alignment, save
        await tester.tap(find.text('Open viewfinder'));
        await tester.pumpAndSettle();
        expect(find.text('Open viewfinder'), findsOneWidget);
        await tester.tap(find.text('Open viewfinder'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Capture'), findsOneWidget);

        await tester.ensureVisible(find.byTooltip('Capture'));
        await tester.tap(find.byTooltip('Capture'));
        await tester.pumpAndSettle();
        expect(find.text('Review photo'), findsOneWidget);
        await tester.ensureVisible(find.text('Save photo'));
        await tester.tap(find.text('Save photo'));
        await tester.pumpAndSettle();
        expect(repo.capturesForTest.length, 3);

        // 2. Open Magic Import, verify EXIF + UnavailablePick + Save
        await tester.ensureVisible(find.text('Magic Import'));
        await tester.tap(find.text('Magic Import'));
        await tester.pumpAndSettle();
        expect(find.textContaining('2026:06:12'), findsOneWidget);
        expect(find.text('Skipped'), findsOneWidget);
        await tester.ensureVisible(find.text('Import selected'));
        await tester.tap(find.text('Import selected'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Import complete'), findsOneWidget);
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // 3. Open Archive -> tap photo -> Move to Recently Deleted -> Restore
        await tester.ensureVisible(find.byIcon(Icons.grid_view_rounded));
        await tester.tap(find.byIcon(Icons.grid_view_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Search date or pose'), findsOneWidget);

        final archiveTile = find.bySemanticsLabel(RegExp('Front ·')).first;
        await tester.ensureVisible(archiveTile);
        await tester.tap(archiveTile);
        await tester.pumpAndSettle();
        expect(find.text('Photo details'), findsOneWidget);
        expect(find.text('Original · Full frame'), findsOneWidget);

        await tester.ensureVisible(find.text('Delete'));
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();

        // Switch to Recently deleted tab
        await tester.ensureVisible(find.text('Recently deleted (30 days)'));
        await tester.tap(find.text('Recently deleted (30 days)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('days left to restore'), findsOneWidget);
        await tester.tap(find.text('Restore photo'));
        await tester.pumpAndSettle();
        expect(
          find.text('No deleted photos in the 30-day recovery window.'),
          findsOneWidget,
        );

        // Navigate to Compare
        await tester.tap(find.byTooltip('Compare'));
        await tester.pumpAndSettle();
        expect(find.text('Slider'), findsOneWidget);
        expect(find.text('Side by side'), findsOneWidget);
        expect(find.text('Ghost overlay'), findsOneWidget);
        expect(find.text('Multi-date (2–4)'), findsOneWidget);

        await tester.ensureVisible(find.text('Multi-date (2–4)'));
        await tester.tap(find.text('Multi-date (2–4)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Day '), findsWidgets);

        // Verify 320x568 viewport at 200% text scaling has zero layout overflows
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();

        // Verify background pause locks vault and wipes decrypted capture state
        gateway.nextAuthResult = false;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(gateway.opened, isNull);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(find.text('Biometric Unlock'), findsOneWidget);
        expect(find.text('Slider'), findsNothing);

        await auth.close();
      },
    );

    test(
      'AndroidPrivateVaultGateway + VaultCaptureRepository saveStagedCapture round-trip over MethodChannel',
      () async {
        const vaultChannel = MethodChannel('app.snapara/private_vault');
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(vaultChannel, (call) async {
              calls.add(call.method);
              final args = (call.arguments as Map?) ?? const {};
              switch (call.method) {
                case 'open':
                  expect(args['account'], 'uid-channel-1');
                  return 'lease-channel-1';
                case 'saveStagedCapture':
                  expect(args['lease'], 'lease-channel-1');
                  expect(args['path'], '/no_backup/snapara-vault/staging/abc123');
                  expect(args['journey'], 'j1');
                  expect(args['pose'], 'front');
                  return {
                    'id': '0123456789abcdef0123456789abcdef',
                    'sha256': 'hash-channel-1',
                    'byteCount': 2048,
                    'takenAt': args['takenAt'],
                    'pose': 'front',
                    'orientation': 6,
                    'journey': 'j1',
                    'thumbnail': 'fedcba9876543210fedcba9876543210',
                  };
                default:
                  return null;
              }
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(vaultChannel, null);
        });

        final gateway = AndroidPrivateVaultGateway(channel: vaultChannel);
        await gateway.open((
          environment: StorageEnvironment.production,
          account: 'uid-channel-1',
        ));
        final repo = VaultCaptureRepository(gateway);
        final saved = await repo.saveCaptured(
          photo: NativePhoto(
            ticket: 't-channel',
            path: '/no_backup/snapara-vault/staging/abc123',
            sha256: 'hash-channel-1',
            preview: _samplePng,
            width: 1080,
            height: 1440,
            orientation: 6,
          ),
          journeyId: 'j1',
          pose: CapturePose.front,
          takenAt: DateTime.utc(2026, 7, 15, 10),
        );
        expect(saved.id, '0123456789abcdef0123456789abcdef');
        expect(saved.sha256, 'hash-channel-1');
        expect(saved.orientation, 6);
        expect(calls, ['open', 'saveStagedCapture']);
      },
    );

    testWidgets(
      'PrivateVaultSessionController invalidates stale lease after inactive->resumed if native session closed',
      (tester) async {
        const vaultChannel = MethodChannel('app.snapara/private_vault');
        var nativeSessionOpen = true;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(vaultChannel, (call) async {
              switch (call.method) {
                case 'readDevicePrivacyFacts':
                  return {
                    'credentialConfigured': true,
                    'deviceLocked': false,
                    'biometricOrCredentialAvailable': true,
                    'bootSession': 1,
                    'elapsedMs': 5000,
                    'wallMs': DateTime.utc(2026, 7, 15).millisecondsSinceEpoch,
                  };
                case 'open':
                  return 'lease-active-1';
                case 'loadWorkspaceOverview':
                  return {
                    'journeyCount': 1,
                    'photoCount': 0,
                    'timelineCount': 0,
                  };
                case 'isSessionOpen':
                  return nativeSessionOpen;
                default:
                  return null;
              }
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(vaultChannel, null);
        });

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final gateway = AndroidPrivateVaultGateway(channel: vaultChannel);
        final session = PrivateVaultSessionController(
          gateway,
          observeAppLifecycle: true,
        );
        addTearDown(session.dispose);

        await session.openAndLoadOverview(
          uid: 'uid-reconcile-1',
          isOnlineVerified: true,
          interactiveUnlock: false,
          promptTitle: 'Unlock',
          promptSubtitle: 'Verify',
          requireBiometricUnlock: false,
        );
        expect(session.isVaultOpen, isTrue);

        // Simulate transient Android pause that closed native VaultHost without Flutter paused state.
        nativeSessionOpen = false;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(session.isVaultOpen, isFalse);
      },
    );

    testWidgets(
      'ProductionCameraPage guards Save photo against duplicate taps while save is in flight',
      (tester) async {
        final saveGate = Completer<void>();
        final repo = _GatedSaveCaptureRepository(saveGate.future);
        final capture = ProductionCaptureController(repo);
        addTearDown(capture.dispose);
        final driver = _FakeCaptureDriver();

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProductionCameraPage(
              driver: driver,
              capture: capture,
              journeyId: 'j1',
              onPhotoSaved: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open viewfinder'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip('Capture'));
        await tester.tap(find.byTooltip('Capture'));
        await tester.pumpAndSettle();
        expect(find.text('Review photo'), findsOneWidget);

        await tester.ensureVisible(find.text('Save photo'));
        await tester.tap(find.text('Save photo'));
        await tester.pump();
        await tester.tap(find.text('Save photo'));
        await tester.pump();
        expect(repo.saveAttempts, 1);

        saveGate.complete();
        await tester.pumpAndSettle();
        expect(find.text('Photo saved'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text("Photo didn't save"), findsNothing);
        expect(find.text("Photo didn\u2019t save"), findsNothing);
        expect(repo.capturesForTest.length, 1);
      },
    );
  });
}

final class _CaptureFakeGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  bool nextAuthResult = true;
  bool forceHashMismatch = false;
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
  int _photos = 0;

  void bumpPhotos() => _photos++;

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
  }) async {
    grants[account] = sample;
  }

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      grants[account];

  @override
  Future<void> clearOfflineGrant(String account) async {
    grants.remove(account);
  }

  @override
  Future<void> open(StorageIdentity identity) async => opened = identity;

  @override
  Future<void> close() async => opened = null;

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 1,
    photoCount: _photos,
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
          'photoCount': _photos,
          'activeDays': _photos > 0 ? 1 : 0,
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
      case 'saveStagedCapture':
        return {
          'id': 'cap-saved',
          'sha256': forceHashMismatch ? 'bad-hash' : 'hash-good',
          'byteCount': _samplePng.length,
          'takenAt': arguments['takenAt'],
          'pose': arguments['pose'],
          'orientation': 1,
          'journey': arguments['journey'],
          'duplicate': false,
        } as T;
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

final class _InMemoryCaptureRepository implements ProductionCaptureRepository {
  _InMemoryCaptureRepository({this.onSavedPhoto});

  final VoidCallback? onSavedPhoto;
  final List<CapturedPhoto> _active = [];
  final List<TrashedPhoto> _trash = [];
  final Set<String> _hashes = {};
  int thumbReadCount = 0;

  List<CapturedPhoto> get capturesForTest => List.unmodifiable(_active);

  void seedPhoto({
    required String id,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
  }) {
    final hash = 'sha-$id';
    _hashes.add(hash);
    _active.add(
      CapturedPhoto(
        id: id,
        sha256: hash,
        byteCount: _samplePng.length,
        takenAt: takenAt,
        pose: pose,
        orientation: 1,
        journey: journeyId,
      ),
    );
  }

  @override
  Future<Uint8List> archiveThumbnail(String original) async {
    thumbReadCount++;
    return _samplePng;
  }

  @override
  Future<Uint8List> read(String id) => readOriginal(id);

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
  }) async {
    final filtered = _active
        .where(
          (p) =>
              (journeyId == null || p.journey == journeyId) &&
              (pose == null || p.pose == pose),
        )
        .toList()
      ..sort((a, b) => b.takenAt.compareTo(a.takenAt));
    return filtered.skip(offset).take(limit).toList();
  }

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async {
    final photo = request.photo as NativePhoto;
    return saveCaptured(
      photo: photo,
      journeyId: request.journey,
      pose: request.pose,
      takenAt: request.takenAt,
    );
  }

  @override
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  }) async {
    final hash = photo.sha256 ?? photo.ticket;
    if (_hashes.contains(hash)) {
      final existing = _active.firstWhere((c) => c.sha256 == hash);
      return CapturedPhoto(
        id: existing.id,
        sha256: existing.sha256,
        byteCount: existing.byteCount,
        takenAt: existing.takenAt,
        pose: existing.pose,
        orientation: existing.orientation,
        journey: existing.journey,
        duplicate: true,
      );
    }
    _hashes.add(hash);
    final saved = CapturedPhoto(
      id: 'cap-${_active.length + 1}',
      sha256: hash,
      byteCount: photo.preview.length,
      takenAt: takenAt,
      pose: pose,
      orientation: photo.orientation ?? 1,
      journey: journeyId,
      exifDate: photo.exifDate,
    );
    _active.add(saved);
    onSavedPhoto?.call();
    return saved;
  }

  @override
  Future<List<CaptureInput>> pickPhotos() async => [
    NativePhoto(
      ticket: 'import-1',
      path: '/private/staging/import-1.jpg',
      sha256: 'hash-import-1',
      preview: _samplePng,
      width: 1,
      height: 1,
      orientation: 1,
      exifDate: '2026:06:12 08:00:00',
      suggestedTakenAt: DateTime.utc(2026, 6, 12, 8),
    ),
    const UnavailablePick(1),
  ];

  @override
  Future<void> discard(NativePhoto photo) async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> moveToRecentlyDeleted(String id, DateTime removedAt) async {
    final idx = _active.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final removed = _active.removeAt(idx);
    _trash.add(
      TrashedPhoto(
        photo: removed,
        removedAt: removedAt,
        purgeAt: removedAt.add(const Duration(days: 30)),
        restorable: true,
      ),
    );
  }

  @override
  Future<List<TrashedPhoto>> listRecentlyDeleted({
    String? journeyId,
    required DateTime now,
  }) async =>
      _trash
          .where((t) => journeyId == null || t.photo.journey == journeyId)
          .toList();

  @override
  Future<void> restoreFromRecentlyDeleted(String id, DateTime now) async {
    final idx = _trash.indexWhere((t) => t.photo.id == id);
    if (idx < 0) return;
    final item = _trash.removeAt(idx);
    _active.add(item.photo);
  }

  @override
  Future<void> permanentlyDeletePhoto(String id) async {
    _active.removeWhere((c) => c.id == id);
    _trash.removeWhere((t) => t.photo.id == id);
  }

  @override
  Future<int> purgeExpired(DateTime now) async {
    final expired = _trash.where((t) => !now.isBefore(t.purgeAt)).length;
    _trash.removeWhere((t) => !now.isBefore(t.purgeAt));
    return expired;
  }
}

final class _FakeCaptureDriver implements DeviceCaptureDriver {
  final _interruptions = StreamController<void>.broadcast();
  bool _granted = false;
  CaptureTexture? _texture;

  @override
  CaptureTexture? get texture => _texture;

  @override
  Stream<void> get interruptions => _interruptions.stream;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async {
    if (!_granted && !requestAccess) return CameraAccess.permission;
    _granted = true;
    _texture = (
      id: 99,
      width: 1080,
      height: 1440,
      quarterTurns: 0,
      mirror: false,
    );
    return CameraAccess.ready;
  }

  @override
  Future<NativePhoto> capture(CameraFacing facing) async => NativePhoto(
    ticket: 'cam-shot-1',
    path: '/private/staging/cam-shot-1.jpg',
    sha256: 'hash-cam-shot-1',
    preview: _samplePng,
    width: 1,
    height: 1,
    orientation: 1,
  );

  @override
  Future<void> close() async {
    _texture = null;
  }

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

final class _InMemoryPreferencesRepository implements PreferencesRepository {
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
}

final class _GatedSaveCaptureRepository extends _InMemoryCaptureRepository {
  _GatedSaveCaptureRepository(this._gate);

  final Future<void> _gate;
  int saveAttempts = 0;

  @override
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  }) async {
    saveAttempts++;
    await _gate;
    return super.saveCaptured(
      photo: photo,
      journeyId: journeyId,
      pose: pose,
      takenAt: takenAt,
      alignment: alignment,
    );
  }
}
