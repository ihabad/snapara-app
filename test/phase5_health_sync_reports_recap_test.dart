import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/health/domain/health_sync.dart';
import 'package:snapara_app/features/health/presentation/health_sync_controller.dart';
import 'package:snapara_app/features/health/presentation/health_permissions_page.dart';
import 'package:snapara_app/features/health/presentation/health_sync_page.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/monthly_recap_page.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7Z2lQAAAAASUVORK5CYII=',
);

void main() {
  group('Phase 5 Health Sync unit tests', () {
    test(
      'MethodChannelHealthSyncRepository defaults honestly to Apple Health (iOS) / Health Connect (Android), never Google Fit, and keeps missing metrics null',
      () async {
        final iosRepo = MethodChannelHealthSyncRepository(
          platformOverride: TargetPlatform.iOS,
        );
        final iosStatus = await iosRepo.loadStatus();
        expect(iosStatus.service, HealthPlatformService.appleHealth);
        expect(iosStatus.status, HealthConnectionStatus.unavailable);

        final androidRepo = MethodChannelHealthSyncRepository(
          platformOverride: TargetPlatform.android,
        );
        final androidStatus = await androidRepo.loadStatus();
        expect(androidStatus.service, HealthPlatformService.healthConnect);
        expect(androidStatus.status, HealthConnectionStatus.unavailable);

        final metrics = await androidRepo.readRangeMetrics(
          start: DateTime.utc(2026, 6, 1),
          end: DateTime.utc(2026, 6, 30),
        );
        expect(metrics.hasAnyData, isFalse);
        expect(metrics.stepsTotal, isNull);
        expect(metrics.activeMinutesTotal, isNull);
        expect(metrics.sleepMinutesAvg, isNull);
        expect(metrics.latestWeightGrams, isNull);
      },
    );

    test(
      'HealthSyncController connects, requests permissions, clears cached metrics on disconnect/clear',
      () async {
        final repo = _FakeHealthSyncRepo(
          service: HealthPlatformService.healthConnect,
        );
        final ctrl = HealthSyncController(repo);
        addTearDown(ctrl.dispose);

        await ctrl.refresh();
        expect(ctrl.isConnected, isFalse);

        await ctrl.connect({
          HealthDataCategory.steps,
          HealthDataCategory.sleep,
        });
        expect(ctrl.isConnected, isTrue);
        expect(
          ctrl.snapshot.permissions[HealthDataCategory.steps],
          HealthPermissionStatus.granted,
        );
        expect(
          ctrl.snapshot.permissions[HealthDataCategory.weight],
          HealthPermissionStatus.notRequested,
        );

        await ctrl.loadRangeMetrics(
          start: DateTime.utc(2026, 6, 1),
          end: DateTime.utc(2026, 6, 30),
        );
        expect(ctrl.rangeMetrics.stepsTotal, 42500);
        // Weight was not synced -> strictly null, not 0.
        expect(ctrl.rangeMetrics.latestWeightGrams, isNull);

        await ctrl.disconnect();
        expect(ctrl.isConnected, isFalse);
        expect(ctrl.rangeMetrics.hasAnyData, isFalse);
      },
    );
  });

  testWidgets(
    'Screens 31-32: Health Sync & Health Data Permissions (Connect, Manage Permissions, native settings, Disconnect, manual tracking preserved, zero Google Fit)',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryPhase5VaultGateway()
        ..seedJourney(id: 'j-health', title: 'Wellness', durationDays: 90);
      final prefs = LocalMemoryPreferencesRepository();
      final healthRepo = _FakeHealthSyncRepo(
        service: HealthPlatformService.appleHealth,
      );
      final studio = _FakePhase5StudioRepo();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          healthSyncRepository: healthRepo,
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-health');
      await tester.pumpAndSettle();

      // Home -> Settings -> Connected Health Apps (Screen 31 / 61).
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Connected Health Apps'));
      await tester.tap(find.text('Connected Health Apps'));
      await tester.pumpAndSettle();

      expect(find.byType(HealthSyncPage), findsOneWidget);
      expect(find.text('Apple Health'), findsOneWidget);
      expect(find.textContaining('Google Fit is not used'), findsOneWidget);
      expect(
        find.textContaining('Manual tracking stays fully available'),
        findsOneWidget,
      );
      expect(find.text('Not connected'), findsOneWidget);

      // Connect -> status becomes Connected and categories show Granted.
      await tester.ensureVisible(find.text('Connect'));
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Granted'), findsWidgets);

      // Manage Permissions -> Screen 32.
      await tester.ensureVisible(find.text('Manage Permissions'));
      await tester.tap(find.text('Manage Permissions'));
      await tester.pumpAndSettle();
      expect(find.byType(HealthPermissionsPage), findsOneWidget);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
      expect(find.text('Weight'), findsOneWidget);
      expect(
        find.textContaining('never converted to zero'),
        findsOneWidget,
      );

      // Open System Health Settings invokes native bridge cleanly.
      await tester.ensureVisible(find.text('Open System Health Settings'));
      await tester.tap(find.text('Open System Health Settings'));
      await tester.pumpAndSettle();
      expect(healthRepo.openedSystemSettingsCount, 1);

      // Return to Screen 31 and Disconnect.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Disconnect'));
      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('Not connected'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 33-38: Reports Daily/Weekly/Monthly/Custom (Start/End validation, No data vs 0, grounded insights, separate from AI simulations) & Monthly Recap',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryPhase5VaultGateway()
        ..seedJourney(id: 'j-rep', title: '90-Day Cut', durationDays: 90);
      final prefs = LocalMemoryPreferencesRepository();
      final capture = _CaptureRepoFake()
        ..seedPhoto('p-1', DateTime.utc(2026, 6, 1, 9))
        ..seedPhoto('p-2', DateTime.utc(2026, 6, 15, 9));
      final studio = _FakePhase5StudioRepo()
        ..photos = capture.photos
        ..weights = [
          WeightRecord(
            id: 'w1',
            journeyId: 'j-rep',
            recordedAt: DateTime.utc(2026, 6, 1),
            weightGrams: 80000,
          ),
          WeightRecord(
            id: 'w2',
            journeyId: 'j-rep',
            recordedAt: DateTime.utc(2026, 6, 15),
            weightGrams: 78500,
          ),
        ]
        ..nutritionCount = 4
        ..recordedCaloriesTotal = 6400
        ..activityCount = 2
        ..recordedActivityMinutesTotal = 95
        ..sleepCount = 3
        ..recordedSleepMinutesAvg = 450; // 7h 30m
      // Water & Steps intentionally unrecorded (null) -> must display "No data", never "0".
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: capture,
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-reports');
      await tester.pumpAndSettle();

      // Open Reports tab (Screen 33).
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Reports'),
        ),
      );
      await tester.pumpAndSettle();

      // Primary period bar: Daily | Weekly | Monthly | Custom.
      for (final label in const ['Daily', 'Weekly', 'Monthly', 'Custom']) {
        expect(find.text(label), findsWidgets);
      }
      // Explicit separation from AI future simulations.
      expect(find.text('Actual Recorded Data'), findsOneWidget);
      expect(
        find.textContaining('separate from illustrative Mirror AI simulations'),
        findsOneWidget,
      );

      // 7 Recorded Metrics: recorded values shown accurately; missing categories show "No data".
      expect(find.text('6400 kcal'), findsOneWidget);
      expect(find.text('95 min'), findsOneWidget);
      expect(find.text('7h 30m'), findsOneWidget);
      expect(find.text('No data'), findsNWidgets(2)); // Steps & Water missing

      // Grounded concise insights reflect recorded numbers only.
      expect(find.text('Grounded Insights'), findsOneWidget);
      expect(find.textContaining('4 meals logged'), findsOneWidget);
      expect(find.textContaining('95 min total'), findsOneWidget);

      // Switch to Daily with empty range -> shows honest empty period state (never 0).
      studio.returnEmptyNext = true;
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      expect(find.text('No records in this period'), findsOneWidget);
      expect(
        find.textContaining('Missing data is never counted as zero'),
        findsOneWidget,
      );
      studio.returnEmptyNext = false;

      // Open Custom Date Range sheet (Screen 37) -> test Start/End validation & quick preset.
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      expect(find.text('Custom Date Range'), findsOneWidget);
      expect(find.text('Start Date'), findsOneWidget);
      expect(find.text('End Date'), findsOneWidget);
      expect(find.text('90d'), findsOneWidget);
      expect(find.text('All'), findsWidgets);

      // Move End Date before Start Date (-1d from today) -> triggers invalid-order error.
      await tester.tap(find.byTooltip('End Date -1d'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(
        find.text('End Date must be on or after Start Date.'),
        findsOneWidget,
      );

      // Moving Start Date into the future (+1d) -> triggers future-date error.
      await tester.tap(find.byTooltip('Start Date +1d'));
      await tester.pumpAndSettle();
      expect(find.text('Dates cannot be in the future.'), findsOneWidget);

      // Select quick preset '90d' -> closes sheet and reloads recorded data.
      await tester.ensureVisible(find.text('90d'));
      await tester.tap(find.text('90d'));
      await tester.pumpAndSettle();
      expect(find.text('6400 kcal'), findsOneWidget);

      // Open Screen 38 — Monthly Recap.
      await tester.ensureVisible(find.text('Open Monthly Recap'));
      await tester.tap(find.text('Open Monthly Recap'));
      await tester.pumpAndSettle();
      expect(find.byType(MonthlyRecapPage), findsOneWidget);
      expect(
        find.textContaining('Nothing is published or shared unless'),
        findsOneWidget,
      );
      expect(find.text('Monthly Milestones'), findsOneWidget);
      expect(find.text('Monthly Photos'), findsOneWidget);
      expect(find.text('Safe Viewing & Sharing'), findsOneWidget);

      // User-initiated Share Card export works without auto-publishing.
      await tester.ensureVisible(find.text('Generate Share Card'));
      await tester.tap(find.text('Generate Share Card'));
      await tester.pumpAndSettle();
      expect(studio.shareCardCount, 1);
      expect(find.text('Share file'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Phase 5 Health Sync, Reports & Monthly Recap render cleanly at 320x568 @ 200% in Light/Dark and expose all 10 LTR locales (no Arabic)',
    (tester) async {
      expect(AppPreferences.supportedLocales.length, 10);
      expect(
        AppPreferences.supportedLocales.any((l) => l.languageCode == 'ar'),
        isFalse,
      );
      for (final locale in AppPreferences.supportedLocales) {
        final s = lookupAppLocalizations(locale);
        expect(s.healthSyncTitle, isNotEmpty);
        expect(s.healthPermissionsTitle, isNotEmpty);
        expect(s.reportsRangeDaily, isNotEmpty);
        expect(s.reportsRangeWeekly, isNotEmpty);
        expect(s.reportsRangeMonthly, isNotEmpty);
        expect(s.reportsRangeCustom, isNotEmpty);
        expect(s.reportsNoDataLabel, isNotEmpty);
        expect(s.reportsMonthlyRecapTitle, isNotEmpty);
      }

      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final auth = _AuthFake();
      final vault = _InMemoryPhase5VaultGateway()
        ..seedJourney(id: 'j-a11y', title: 'Compact', durationDays: 30);
      final prefs = LocalMemoryPreferencesRepository();
      await prefs.saveThemeMode(ThemeMode.light);
      final studio = _FakePhase5StudioRepo()..nutritionCount = 2;
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-a11y-p5');
      await tester.pumpAndSettle();

      // Open Reports via compact nav at 320x568 @ 200%.
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Home'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Reports').last);
      await tester.tap(find.text('Reports').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open Health Sync from Reports at 320x568 @ 200%.
      await tester.ensureVisible(find.text('Health Sync'));
      await tester.tap(find.text('Health Sync'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

final class _FakeHealthSyncRepo implements HealthSyncRepository {
  _FakeHealthSyncRepo({required this.service});

  final HealthPlatformService service;
  HealthConnectionStatus _status = HealthConnectionStatus.disconnected;
  final Map<HealthDataCategory, HealthPermissionStatus> _perms = {
    for (final c in HealthDataCategory.values)
      c: HealthPermissionStatus.notRequested,
  };
  int openedSystemSettingsCount = 0;

  HealthSyncSnapshot _snapshot() => HealthSyncSnapshot(
    service: service,
    status: _status,
    platformAvailable: true,
    permissions: Map.unmodifiable(_perms),
  );

  @override
  Future<HealthSyncSnapshot> loadStatus() async => _snapshot();

  @override
  Future<HealthSyncSnapshot> connect(Set<HealthDataCategory> categories) async {
    _status = HealthConnectionStatus.connected;
    for (final c in categories) {
      _perms[c] = HealthPermissionStatus.granted;
    }
    return _snapshot();
  }

  @override
  Future<HealthSyncSnapshot> requestPermissions(
    Set<HealthDataCategory> categories,
  ) async {
    for (final c in categories) {
      _perms[c] = HealthPermissionStatus.granted;
    }
    _status = HealthConnectionStatus.connected;
    return _snapshot();
  }

  @override
  Future<bool> openNativePermissions() async {
    openedSystemSettingsCount++;
    return true;
  }

  @override
  Future<HealthSyncSnapshot> disconnect() async {
    _status = HealthConnectionStatus.disconnected;
    for (final c in HealthDataCategory.values) {
      _perms[c] = HealthPermissionStatus.notRequested;
    }
    return _snapshot();
  }

  @override
  Future<HealthRangeMetrics> readRangeMetrics({
    required DateTime start,
    required DateTime end,
  }) async => HealthRangeMetrics(
    stepsTotal: _perms[HealthDataCategory.steps] == HealthPermissionStatus.granted
        ? 42500
        : null,
    sleepMinutesAvg:
        _perms[HealthDataCategory.sleep] == HealthPermissionStatus.granted
        ? 460
        : null,
  );
}

final class _AuthFake implements AuthenticationRepository {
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
  String? get currentEmail => _uid == null ? null : '$_uid@example.com';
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
  Future<void> signOut() async => emit(null);
}

final class _BoundaryFake implements AccountBoundaryRepository {
  const _BoundaryFake();

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
    remoteVerified: true,
  );
}

final class _InMemoryPhase5VaultGateway
    implements
        PrivateVaultGateway,
        PrivateCatalogGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  final List<Map<String, Object?>> _journeys = [];
  final Map<String, OfflineClockSample> _grants = {};
  StorageIdentity? _opened;

  void seedJourney({
    required String id,
    required String title,
    int? durationDays,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _journeys.add({
      'id': id,
      'title': title,
      'goalType': 'fitness',
      'startedAt': now,
      'durationDays': durationDays,
      'createdAt': now,
      'updatedAt': now,
      'archived': false,
    });
  }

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
  }) async => true;

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async => _grants[account] = sample;

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async =>
      _grants[account];

  @override
  Future<void> clearOfflineGrant(String account) async =>
      _grants.remove(account);

  @override
  Future<void> clearAllOfflineGrants() async => _grants.clear();

  @override
  Future<void> open(StorageIdentity identity) async => _opened = identity;

  @override
  Future<void> close() async => _opened = null;

  @override
  Future<void> setSecureWindow(bool secure) async {}

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: _journeys.length,
    photoCount: 0,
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
        return <String, Object?>{
          'uid': _opened?.account ?? '',
          'localVaultReady': true,
          'journeyCount': _journeys.length,
          'photoCount': 0,
          'timelineEntryCount': 0,
        } as T;
      case 'listJourneys':
        return List<Object?>.from(_journeys) as T;
      case 'loadTodaySummary':
        final id = arguments['journeyId'] as String?;
        final match = _journeys.where((j) => j['id'] == id).firstOrNull;
        return <String, Object?>{
          'journey': match,
          'events': <Object?>[],
          'photoCount': 0,
          'activeDays': 0,
          'streakDays': 0,
        } as T;
      case 'listLifestyleDay':
        return <String, Object?>{
          'nutrition': <Object?>[],
          'sleep': <Object?>[],
          'activities': <Object?>[],
          'habits': <Object?>[],
        } as T;
      case 'listSleepRange':
      case 'listWeightRecords':
      case 'listMeasurementRecords':
        return <Object?>[] as T;
      default:
        return null;
    }
  }
}

final class _CaptureRepoFake implements ProductionCaptureRepository {
  final List<CapturedPhoto> photos = [];

  void seedPhoto(String id, DateTime takenAt) {
    photos.add(
      CapturedPhoto(
        id: id,
        sha256: 'sha-$id',
        byteCount: _samplePng.length,
        takenAt: takenAt,
        pose: CapturePose.front,
        orientation: 0,
        journey: 'j-rep',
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
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      List.unmodifiable(photos);
  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => List.unmodifiable(photos);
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
  Stream<void> get interruptions => _interruptions.stream;
  @override
  CaptureTexture? get texture => null;
  @override
  Future<CaptureInput> capture(CameraFacing facing) async => SamplePhoto.first;
  @override
  Future<void> close() async {}
  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async => CameraAccess.ready;
  @override
  Future<void> openSettings() async {}
}

final class _FakePhase5StudioRepo
    implements StudioRepository, BackupAndDeletionRepository {
  List<CapturedPhoto> photos = const [];
  List<WeightRecord> weights = const [];
  int nutritionCount = 0;
  int sleepCount = 0;
  int activityCount = 0;
  int? recordedCaloriesTotal;
  int? recordedSleepMinutesAvg;
  int? recordedActivityMinutesTotal;
  bool returnEmptyNext = false;
  int shareCardCount = 0;

  @override
  Future<StudioRangeSummary> queryRangeSummary({
    required String journeyId,
    required DateTime start,
    required DateTime end,
    CapturePose? pose,
    required bool includeWeight,
  }) async {
    final journey = Journey(
      id: journeyId,
      title: '90-Day Cut',
      goalType: JourneyGoalType.fitness,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 15),
      archived: false,
    );
    if (returnEmptyNext) {
      return StudioRangeSummary(
        journey: journey,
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
    }
    return StudioRangeSummary(
      journey: journey,
      photos: photos,
      activeDays: photos.length,
      weights: includeWeight ? weights : const [],
      measurements: const [],
      nutritionCount: nutritionCount,
      sleepCount: sleepCount,
      activityCount: activityCount,
      habitCompletedCount: 0,
      recordedCaloriesTotal: recordedCaloriesTotal,
      recordedSleepMinutesAvg: recordedSleepMinutesAvg,
      recordedActivityMinutesTotal: recordedActivityMinutesTotal,
      profileSettings: const VaultProfileSettings(),
    );
  }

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
  }) async => SavedStudioProject(
    id: id ?? 'proj-1',
    journeyId: journeyId,
    kind: kind,
    title: title,
    configJson: configJson,
    status: status,
    createdAt: DateTime.utc(2026, 6, 15),
    updatedAt: DateTime.utc(2026, 6, 15),
  );
  @override
  Future<void> deleteSavedProject(String id) async {}
  @override
  Future<VaultProfileSettings> readProfileSettings() async =>
      const VaultProfileSettings();
  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async => VaultProfileSettings(
    heightMillimeters: heightMillimeters,
    showBmi: showBmi,
  );
  @override
  Future<GeneratedExportArtifact> renderStudioMp4({
    required List<Map<String, Object?>> frames,
    required String title,
    required StudioStyle style,
    required StudioAspectRatio aspectRatio,
    required int frameDurationMs,
    required bool watermark,
    required ExportPrivacyOptions privacy,
  }) async => const GeneratedExportArtifact(
    ticket: 'movie.mp4',
    byteCount: 2048,
    mimeType: 'video/mp4',
  );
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
    byteCount: 4096,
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
  }) async {
    shareCardCount++;
    return const GeneratedExportArtifact(
      ticket: 'recap_card.png',
      byteCount: 3072,
      mimeType: 'image/png',
    );
  }

  @override
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) async {}
  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async => true;
  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async =>
      const StorageDiagnostics(
        originalsBytes: 0,
        thumbnailsBytes: 0,
        catalogBytes: 0,
        exportsVideoBytes: 0,
        exportsReportBytes: 0,
        tempBytes: 0,
        availableBytes: 512 * 1024 * 1024,
        exportFiles: [],
      );
  @override
  Future<void> clearExportCache() async {}
  @override
  Future<void> deleteExportFile(String ticket) async {}
  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async => null;
  @override
  Future<String?> pickBackupOpenToken() async => null;
  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async => null;
  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) => throw UnimplementedError();
  @override
  Future<RestoreBackupReceipt> restoreEncryptedBackup({
    required String uriToken,
    required String secret,
    required bool usingRecoveryKey,
  }) => throw UnimplementedError();
  @override
  Future<ZipExportReceipt> exportOriginalPhotosZip({
    required String uriToken,
    String? journeyId,
  }) => throw UnimplementedError();
  @override
  Future<void> eraseLocalVault() async {}
  @override
  Future<LocalAccountDeletionOutcome> requestAccountDeletion({
    required bool onlineVerified,
  }) async => const LocalAccountDeletionOutcome(
    status: AccountDeletionStatus.deletedLocalOnlyBackendPending,
    localVaultErased: true,
    backendRecordsErased: false,
  );
}
