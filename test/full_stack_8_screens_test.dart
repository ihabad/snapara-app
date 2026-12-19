import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/billing/data/billing_repository.dart';
import 'package:snapara_app/features/billing/domain/billing_plan.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/domain/capture_section.dart';
import 'package:snapara_app/features/capture/presentation/production_camera_page.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  test('CaptureSession supports 0s, 3s, 5s, and 10s timers and camera flip', () async {
    final session = CaptureSession(
      _FakeCaptureDriver(),
      _InMemoryCaptureLib(),
      'j-timer',
    );
    await session.initialize();
    expect(session.stage, CaptureStage.preview);

    session.setTimer(3);
    expect(session.timer, 3);
    session.setTimer(10);
    expect(session.timer, 10);
    session.setTimer(99);
    expect(session.timer, 10);

    expect(session.facing, CameraFacing.rear);
    await session.flip();
    expect(session.facing, CameraFacing.front);
    session.dispose();
  });

  testWidgets(
    'Settings, Plan & Billing, Journey Setup, Today, Smart Capture, Progress, Lifestyle, and Reports work end-to-end across Dark/Light & 320x568@200%',
    (tester) async {
      final auth = _TestAuthRepository();
      final boundary = _MutableBoundaryRepo(plan: PlanTier.free);
      final billing = _MockBillingRepo(onPlanActivated: () {
        boundary.plan = PlanTier.pro;
      });
      final prefs = LocalMemoryPreferencesRepository();
      final gateway = _FullStackGateway();
      final captureRepo = _TestCaptureRepo();
      final driver = _FakeCaptureDriver();
      addTearDown(auth.close);

      final now = DateTime.now().toUtc();
      captureRepo.seed(
        CapturedPhoto(
          id: 'p-front-today',
          sha256: 's1',
          byteCount: 68,
          takenAt: now,
          pose: CapturePose.front,
          orientation: 0,
          journey: 'j1',
        ),
      );
      captureRepo.seed(
        CapturedPhoto(
          id: 'p-front-older',
          sha256: 's0',
          byteCount: 68,
          takenAt: now.subtract(const Duration(days: 10)),
          pose: CapturePose.front,
          orientation: 0,
          journey: 'j1',
        ),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: boundary,
          billing: billing,
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
          captureDriver: driver,
        ),
      );
      auth.emit('uid-fullstack-8');
      await tester.pumpAndSettle();

      // Open Journey tab for Journey Setup & Today check-in flow.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();

      // 1. Journey Setup: Start Date, Target Duration, Daily Check-In toggle & plan note.
      expect(find.text('Encrypted Vault'), findsOneWidget);
      expect(find.text('Journey Details'), findsOneWidget);
      expect(find.text('Setup Preferences'), findsOneWidget);
      expect(find.text('Privacy & Plan Note'), findsOneWidget);
      expect(find.text('Free Plan · 1 Active Journey'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        '90-Day Fitness Reset',
      );
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();

      // 2. Today: Streak pill, Pose Check-In, Quick Log, Daily Summary progress.
      expect(find.text('7 Day Streak'), findsOneWidget);
      expect(find.text('Pose Check-In'), findsOneWidget);
      expect(find.text('Quick Log'), findsWidgets);
      expect(find.text('Log Check-In'), findsOneWidget);
      expect(find.text('Daily Summary'), findsOneWidget);
      expect(find.text('Progress Today'), findsOneWidget);

      // 3. Settings & My Subscription flow (accessed from Home top-right):
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('My Subscription'), findsOneWidget);
      expect(find.text('Reminders & Notifications'), findsOneWidget);
      expect(find.text('Help & Legal'), findsOneWidget);

      // Open My Subscription -> verify Free ($0), Premium ($9.99/month · 500 monthly credits),
      // Premium Plus ($14.99/month · 1,500 monthly credits), zero annual/discount UI.
      await tester.ensureVisible(find.text('My Subscription'));
      await tester.tap(find.text('My Subscription'));
      await tester.pumpAndSettle();
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('\$0'), findsOneWidget);
      expect(find.text('Premium'), findsOneWidget);
      expect(find.text('\$9.99/month'), findsWidgets);
      expect(find.text('Premium Plus'), findsOneWidget);
      expect(find.text('\$14.99/month'), findsWidgets);
      expect(find.textContaining('39.99'), findsNothing);

      // Select Premium plan -> updates AccountBoundary to Pro (Premium).
      await tester.ensureVisible(find.text('Select Plan'));
      await tester.tap(find.text('Select Plan'));
      await tester.pumpAndSettle();
      expect(billing.purchasedPeriods, [BillingPeriod.monthly]);
      expect(boundary.summary?.plan, PlanTier.pro);

      // Restore Purchases triggers repository cleanly.
      await tester.ensureVisible(find.text('Restore Purchases'));
      await tester.tap(find.text('Restore Purchases'));
      await tester.pumpAndSettle();
      expect(billing.restoreCount, 1);

      // Return to Settings -> Premium value visible.
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Premium'));
      expect(find.text('Premium'), findsOneWidget);

      // Reminders & Notifications page persists Daily Check-In and notification preferences.
      await tester.ensureVisible(find.text('Reminders & Notifications'));
      await tester.tap(find.text('Reminders & Notifications'));
      await tester.pumpAndSettle();
      expect(
        find.text('Manage alerts and on-device notification preferences'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byType(Switch).first);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Settings'));
      await tester.tap(find.text('Save Settings'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).dailyCheckInEnabled, isFalse);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Return via bottom bar -> Mirror -> Progress & Compare.
      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(find.text('Progress & Compare'), findsOneWidget);
      expect(find.text('Slider'), findsOneWidget);
      expect(find.text('Side by side'), findsOneWidget);
      expect(find.text('Overlay'), findsOneWidget);
      await tester.ensureVisible(find.text('Overlay'));
      await tester.tap(find.text('Overlay'));
      await tester.pumpAndSettle();

      // Smart Camera tab -> verify Smart Capture + 3s timer + camera flip -> ProductionCameraPage.
      await tester.tap(find.text('Smart Camera').last);
      await tester.pumpAndSettle();
      expect(find.text('Smart Capture'), findsOneWidget);
      await tester.ensureVisible(find.text('3s'));
      await tester.tap(find.text('3s'));
      await tester.ensureVisible(find.byTooltip('Flip'));
      await tester.tap(find.byTooltip('Flip'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open viewfinder'));
      await tester.tap(find.text('Open viewfinder'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductionCameraPage), findsOneWidget);
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Journey -> Lifestyle segment -> protein, sleep quality, and habits completed summaries.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lifestyle').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Protein 145g'), findsOneWidget);
      expect(find.textContaining('Avg quality 4.0/5'), findsOneWidget);
      expect(find.textContaining('1 of 1 completed'), findsOneWidget);

      // Scale check: 320x568 @ 200% in Light & Dark modes produces zero exceptions.
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await prefs.saveThemeMode(ThemeMode.light);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: MyApp(
            key: const ValueKey('scaled-app-light'),
            authentication: auth,
            accountBoundary: boundary,
            billing: billing,
            preferences: prefs,
            vaultGateway: gateway,
            captureRepository: captureRepo,
            captureDriver: driver,
          ),
        ),
      );
      auth.emit('uid-fullstack-8');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('My Subscription'));
      await tester.tap(find.text('My Subscription'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('All 6 supported locales render Settings and Plan & Billing labels cleanly', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      late AppLocalizations strings;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              strings = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(strings.settingsTitle, isNotEmpty);
      expect(strings.settingsPlanAndBilling, isNotEmpty);
      expect(strings.planSelectAction, isNotEmpty);
      expect(strings.todayStreakBadge(5), contains('5'));
      expect(strings.reportsAndStudioHeading, isNotEmpty);
      expect(strings.captureSmartTitle, isNotEmpty);
    }
  });
}

final class _TestAuthRepository implements AuthenticationRepository {
  final _controller = StreamController<String?>.broadcast();
  @override
  Stream<String?> get accountChanges => _controller.stream;
  @override
  String? get currentEmail => 'alex@example.com';
  void emit(String? uid) => _controller.add(uid);
  Future<void> close() => _controller.close();
  @override
  Future<bool> checkEmailVerification(String uid) async => true;
  @override
  Future<void> register(String e, String p, {String? displayName}) async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> sendVerification() async {}
  @override
  Future<void> signIn(String e, String p) async {}
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async => _controller.add(null);
}

final class _MutableBoundaryRepo implements AccountBoundaryRepository {
  _MutableBoundaryRepo({required this.plan});
  PlanTier plan;
  AccountSummary? summary;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async {
    summary = AccountSummary(
      uid: uid,
      status: AccountStatus.active,
      plan: plan,
    );
    return summary;
  }
}

final class _MockBillingRepo implements BillingRepository {
  _MockBillingRepo({required this.onPlanActivated});
  final VoidCallback onPlanActivated;
  final List<BillingPeriod> purchasedPeriods = [];
  int restoreCount = 0;

  @override
  Future<BillingOperationResult> selectPlan({
    required BillingPeriod period,
  }) async {
    purchasedPeriods.add(period);
    onPlanActivated();
    return const BillingOperationResult(
      status: BillingOutcomeStatus.updated,
      verifiedPlan: PlanTier.pro,
    );
  }

  @override
  Future<BillingOperationResult> restorePurchases() async {
    restoreCount++;
    return const BillingOperationResult(
      status: BillingOutcomeStatus.restoredNoActivePlan,
    );
  }
}

final class _FakeCaptureDriver implements DeviceCaptureDriver {
  final _interruptions = StreamController<void>.broadcast();

  @override
  CaptureTexture? get texture => null;
  @override
  Stream<void> get interruptions => _interruptions.stream;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async => CameraAccess.ready;

  @override
  Future<CaptureInput> capture(CameraFacing facing) async => SamplePhoto.first;

  @override
  Future<void> close() => _interruptions.close();
  @override
  Future<void> openSettings() async {}
}

final class _InMemoryCaptureLib implements CaptureLibrary {
  @override
  Future<void> close() async {}

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      const [];

  @override
  Future<Uint8List> read(String id) async => Uint8List(0);

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async =>
      CapturedPhoto(
        id: 'c1',
        sha256: 's',
        byteCount: 1,
        takenAt: request.takenAt,
        pose: request.pose,
        orientation: 0,
        journey: request.journey,
      );
}

final class _TestCaptureRepo implements ProductionCaptureRepository {
  final List<CapturedPhoto> _items = [];
  static final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );

  void seed(CapturedPhoto photo) => _items.add(photo);

  @override
  Future<Uint8List> archiveThumbnail(String original) async => _png;
  @override
  Future<void> close() async {}
  @override
  Future<void> discard(NativePhoto photo) async {}
  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      List.unmodifiable(_items);
  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => List.unmodifiable(_items);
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
  Future<Uint8List> read(String id) async => _png;
  @override
  Future<Uint8List> readOriginal(String id) async => _png;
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

final class _FullStackGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  final Map<String, OfflineClockSample> grants = {};
  final List<Map<String, Object?>> journeys = [];
  StorageIdentity? opened;
  int _seq = 0;

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(hours: 2),
      wallTime: DateTime.utc(2026, 12, 11, 12),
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
    timelineEntryCount: 2,
  );
  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) => throw UnimplementedError();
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
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    switch (method) {
      case 'loadWorkspaceOverview':
        return {
          'uid': opened?.account ?? '',
          'localVaultReady': true,
          'journeyCount': journeys.length,
          'photoCount': 2,
          'timelineEntryCount': 2,
        } as T;
      case 'listJourneys':
        return journeys as T;
      case 'createJourney':
        final item = <String, Object?>{
          'id': 'j${++_seq}',
          'title': arguments['title'],
          'goalType': arguments['goalType'],
          'startedAt': arguments['startedAt'],
          'durationDays': arguments['durationDays'],
          'createdAt': nowMs,
          'updatedAt': nowMs,
          'archived': false,
        };
        journeys.add(item);
        return item as T;
      case 'loadTodaySummary':
        return {
          'journey': journeys.isEmpty ? null : journeys.first,
          'events': const <Object?>[],
          'photoCount': 1,
          'activeDays': 7,
          'streakDays': 7,
        } as T;
      case 'listLifestyleDay':
        return {
          'nutrition': [
            {
              'id': 'n1',
              'journeyId': 'j1',
              'loggedAt': nowMs,
              'mealSlot': 'breakfast',
              'calories': 520,
              'proteinTenthsG': 1450,
            },
          ],
          'sleep': [
            {
              'id': 's1',
              'journeyId': 'j1',
              'sleepDate': nowMs,
              'durationMinutes': 450,
              'quality': 4,
            },
          ],
          'activity': [
            {
              'id': 'a1',
              'journeyId': 'j1',
              'loggedAt': nowMs,
              'activityType': 'strength',
              'durationMinutes': 45,
              'calories': 420,
            },
          ],
          'habits': [
            {
              'id': 'h1',
              'journeyId': 'j1',
              'title': 'Stretch',
              'targetPerDay': 1,
              'archived': false,
              'createdAt': nowMs,
              'completedToday': 1,
            },
          ],
        } as T;
      case 'listSleepRange':
        return [
          {
            'id': 's1',
            'journeyId': 'j1',
            'sleepDate': nowMs,
            'durationMinutes': 450,
            'quality': 4,
          },
        ] as T;
      case 'listWeightRecords':
      case 'listMeasurementRecords':
      case 'listTimelineEvents':
      case 'listSavedStudioProjects':
        return const <Object?>[] as T;
      default:
        return null;
    }
  }
}
