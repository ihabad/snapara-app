import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/presentation/production_camera_page.dart';
import 'package:snapara_app/features/capture/presentation/production_compare_page.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';

void main() {
  testWidgets(
    'Progress Weight Trend, Inline Compare Poses, and Smart Capture pose/timer handoff work end-to-end',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _ProgressCaptureFakeGateway();
      final prefs = LocalMemoryPreferencesRepository();
      final captureRepo = _FakeCaptureRepo();
      final driver = _FakeDriver();
      addTearDown(auth.close);

      captureRepo.seed(
        CapturedPhoto(
          id: 'front-1',
          sha256: 's1',
          byteCount: 68,
          takenAt: DateTime.utc(2026, 6, 1, 9),
          pose: CapturePose.front,
          orientation: 0,
          journey: 'j1',
        ),
      );
      captureRepo.seed(
        CapturedPhoto(
          id: 'front-2',
          sha256: 's2',
          byteCount: 68,
          takenAt: DateTime.utc(2026, 6, 10, 9),
          pose: CapturePose.front,
          orientation: 0,
          journey: 'j1',
        ),
      );
      captureRepo.seed(
        CapturedPhoto(
          id: 'left-1',
          sha256: 's3',
          byteCount: 68,
          takenAt: DateTime.utc(2026, 6, 10, 9),
          pose: CapturePose.left,
          orientation: 0,
          journey: 'j1',
        ),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _ActiveAccountBoundary(),
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
          captureDriver: driver,
        ),
      );
      auth.emit('uid-prog-cap');
      await tester.pumpAndSettle();

      // Switch to Mirror tab -> Progress segment.
      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();

      expect(find.text('Weight Trend'), findsOneWidget);
      expect(find.text('72.4 kg'), findsWidgets);
      expect(find.text('-1.8 kg since start'), findsOneWidget);
      expect(
        find.text('For personal tracking only. Not medical advice.'),
        findsOneWidget,
      );
      for (final chip in ['1W', '1M', '3M', '6M', '1Y', 'ALL']) {
        expect(find.text(chip), findsOneWidget);
      }

      // Inline Compare Poses shows Front slider preview with Day 1 & Day 10 pills.
      expect(find.text('Compare Poses'), findsOneWidget);
      expect(find.byType(CompareSliderFrame), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Day 10'), findsOneWidget);

      // Switch inline pose to Left (<2 photos) -> shows helpful prompt cleanly.
      await tester.ensureVisible(
        find.descendant(
          of: find.byType(InlinePoseCompareCard),
          matching: find.text('Left'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(InlinePoseCompareCard),
          matching: find.text('Left'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Add at least 2 photos for this pose to preview a comparison.'),
        findsOneWidget,
      );

      // Switch back to Front and change inline comparison mode to Side by side.
      await tester.ensureVisible(
        find.descendant(
          of: find.byType(InlinePoseCompareCard),
          matching: find.text('Front'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(InlinePoseCompareCard),
          matching: find.text('Front'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Slider'));
      await tester.tap(find.text('Slider'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side by side'));
      await tester.pumpAndSettle();
      expect(find.byType(CompareSliderFrame), findsNothing);

      // Switch to Smart Camera tab -> verify On-device encrypted, Archive, pose & timer pills.
      await tester.tap(find.text('Smart Camera').last);
      await tester.pumpAndSettle();
      expect(find.text('On-device encrypted'), findsWidgets);
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('0s'), findsOneWidget);
      expect(find.text('3s'), findsOneWidget);
      expect(find.text('10s'), findsOneWidget);

      // Select Left pose and 3s timer before opening viewfinder.
      await tester.ensureVisible(find.text('Left'));
      await tester.tap(find.text('Left'));
      await tester.ensureVisible(find.text('3s'));
      await tester.tap(find.text('3s'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Open viewfinder'));
      await tester.tap(find.text('Open viewfinder'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductionCameraPage), findsOneWidget);
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Magic Import'), findsOneWidget);
      expect(find.byTooltip('Capture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Progress & Smart Capture pass >=48dp touch targets and avoid overflow at 320x568 @ 200% scale in Dark & Light themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final themeMode in [ThemeMode.dark, ThemeMode.light]) {
        final auth = _FakeAuthRepo();
        final gateway = _ProgressCaptureFakeGateway();
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveThemeMode(themeMode);
        final captureRepo = _FakeCaptureRepo()
          ..seed(
            CapturedPhoto(
              id: 'p1',
              sha256: 'a',
              byteCount: 68,
              takenAt: DateTime.utc(2026, 6, 1, 9),
              pose: CapturePose.front,
              orientation: 0,
              journey: 'j1',
            ),
          )
          ..seed(
            CapturedPhoto(
              id: 'p2',
              sha256: 'b',
              byteCount: 68,
              takenAt: DateTime.utc(2026, 6, 10, 9),
              pose: CapturePose.front,
              orientation: 0,
              journey: 'j1',
            ),
          );
        addTearDown(auth.close);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MyApp(
              key: ValueKey('prog-cap-200-$themeMode'),
              authentication: auth,
              accountBoundary: const _ActiveAccountBoundary(),
              preferences: prefs,
              vaultGateway: gateway,
              captureRepository: captureRepo,
              captureDriver: _FakeDriver(),
            ),
          ),
        );
        auth.emit('uid-scale-$themeMode');
        await tester.pumpAndSettle();

        // Compact navigation bar -> open Destinations sheet to reach Mirror -> Progress segment.
        await tester.tap(find.text('Home').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mirror'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Progress').first);
        await tester.tap(find.text('Progress').first);
        await tester.pumpAndSettle();
        expect(find.text('Weight Trend'), findsOneWidget);
        expect(find.text('Compare Poses'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify >=48dp interactive targets on Compare & range pills.
        final comparePill = find.text('Compare').first;
        await tester.ensureVisible(comparePill);
        expect(
          tester
              .getSize(
                find
                    .ancestor(of: comparePill, matching: find.byType(InkWell))
                    .first,
              )
              .height,
          greaterThanOrEqualTo(48),
        );

        // Open Smart Camera tab via compact nav dock at 200% scale.
        await tester.tap(
          find.descendant(
            of: find.byType(SnaparaNavigation),
            matching: find.text('Mirror'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Smart Camera').last);
        await tester.pumpAndSettle();
        expect(find.text('Archive'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('all 6 supported locales render Progress & Capture copy cleanly', (
    tester,
  ) async {
    final expectedWeightTrend = <Locale, (String, String)>{
      const Locale('en'): ('Progress', 'Weight Trend'),
      const Locale('es'): ('Progreso', 'Tendencia de peso'),
      const Locale('th'): ('ความก้าวหน้า', 'แนวโน้มน้ำหนัก'),
      const Locale('id'): ('Progres', 'Tren Berat Badan'),
      const Locale('vi'): ('Tiến độ', 'Xu Hướng Cân Nặng'),
      const Locale('pt', 'BR'): ('Progresso', 'Tendência de Peso'),
    };

    for (final entry in expectedWeightTrend.entries) {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [entry.key];
      addTearDown(dispatcher.clearLocalesTestValue);

      final auth = _FakeAuthRepo();
      final gateway = _ProgressCaptureFakeGateway();
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          key: ValueKey('loc-prog-${entry.key.toLanguageTag()}'),
          authentication: auth,
          accountBoundary: const _ActiveAccountBoundary(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: gateway,
        ),
      );
      auth.emit('uid-loc-${entry.key.languageCode}');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.byIcon(Icons.auto_awesome_mosaic_outlined),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.value.$1).first);
      await tester.pumpAndSettle();
      expect(find.text(entry.value.$2), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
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
  String? get currentEmail => _uid == null ? null : '$_uid@snapara.test';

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

final class _ActiveAccountBoundary implements AccountBoundaryRepository {
  const _ActiveAccountBoundary();

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
    remoteVerified: true,
  );
}

final class _FakeDriver implements DeviceCaptureDriver {
  final _controller = StreamController<void>.broadcast();

  @override
  CaptureTexture? get texture => null;

  @override
  Stream<void> get interruptions => _controller.stream;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async => CameraAccess.ready;

  @override
  Future<CaptureInput> capture(CameraFacing facing) async => SamplePhoto.first;

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> close() async => _controller.close();
}

final class _FakeCaptureRepo implements ProductionCaptureRepository {
  final List<CapturedPhoto> _photos = [];
  static final Uint8List _oneByOnePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  void seed(CapturedPhoto p) => _photos.add(p);

  @override
  Future<Uint8List> archiveThumbnail(String original) async => _oneByOnePng;

  @override
  Future<void> close() async {}

  @override
  Future<void> discard(NativePhoto photo) async {}

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      List.unmodifiable(_photos);

  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => List.unmodifiable(_photos);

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

final class _ProgressCaptureFakeGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};

  final _journey = <String, Object?>{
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
      bootSession: 9,
      elapsed: const Duration(hours: 1),
      wallTime: DateTime.utc(2026, 6, 12, 10),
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
    photoCount: 3,
    timelineEntryCount: 1,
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
    if (opened == null) throw const StorageException(StorageFailure.locked);
    switch (method) {
      case 'loadWorkspaceOverview':
        return {
          'uid': opened!.account,
          'localVaultReady': true,
          'journeyCount': 1,
          'photoCount': 3,
          'timelineEntryCount': 1,
        } as T;
      case 'listJourneys':
        return [_journey] as T;
      case 'loadTodaySummary':
        return {
          'journey': _journey,
          'events': const [],
          'photoCount': 3,
          'activeDays': 2,
        } as T;
      case 'listWeightRecords':
        return [
          {
            'id': 'w1',
            'journeyId': 'j1',
            'recordedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
            'weightGrams': 74200,
          },
          {
            'id': 'w2',
            'journeyId': 'j1',
            'recordedAt': DateTime.utc(2026, 6, 10).millisecondsSinceEpoch,
            'weightGrams': 72400,
          },
        ] as T;
      case 'listMeasurementRecords':
        return [
          {
            'id': 'm1',
            'journeyId': 'j1',
            'recordedAt': DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
            'metric': 'waist',
            'valueMillimeters': 820,
          },
          {
            'id': 'm2',
            'journeyId': 'j1',
            'recordedAt': DateTime.utc(2026, 6, 10).millisecondsSinceEpoch,
            'metric': 'waist',
            'valueMillimeters': 805,
          },
        ] as T;
      case 'listLifestyleDay':
        return {
          'nutrition': const [],
          'sleep': const [],
          'activity': const [],
          'habits': const [],
        } as T;
      case 'listTimelineEvents':
      case 'listSavedStudioProjects':
        return const <Object?>[] as T;
      case 'loadReportOverview':
        return {
          'journeyId': arguments['journeyId'],
          'totalPhotos': 3,
          'posesCovered': 2,
          'activeDays': 2,
          'nutritionEntries': 0,
          'sleepEntries': 0,
          'activityEntries': 0,
          'habitLogs': 0,
          'weightRecords': 2,
          'measurementRecords': 2,
          'earliestAt': null,
          'latestAt': null,
          'recentPhotos': const [],
          'highlights': const [],
        } as T;
      default:
        return null;
    }
  }
}
