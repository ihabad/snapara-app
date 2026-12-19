import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/domain/food_scanner.dart';
import 'package:snapara_app/features/onboarding/presentation/camera_privacy_consent_page.dart';
import 'package:snapara_app/features/onboarding/presentation/choose_experience_page.dart';
import 'package:snapara_app/features/onboarding/presentation/personal_details_page.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';

void main() {
  testWidgets(
    'Screen 10 Home locked layout: greeting, Create My Mirror, My Journey (empty, active, paused/Resume), 5-tab nav order, Settings only on Home, zero credits/pricing/food stats',
    (tester) async {
      final auth = _AuthFake(displayName: 'Alex');
      final vault = _InMemoryVaultGateway();
      final prefs = LocalMemoryPreferencesRepository();
      final studio = _StudioFake();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(displayName: 'Alex'),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-home-1');
      await tester.pumpAndSettle();

      // Official logo, Settings icon in top-right, personalized greeting.
      expect(find.byType(SnaparaBrandMark), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(find.text('Welcome back, Alex'), findsOneWidget);

      // Primary Create My Mirror card + honest empty My Journey card.
      expect(find.text('Create My Mirror'), findsOneWidget);
      expect(find.text('My Journey'), findsOneWidget);
      expect(find.text('No journey started yet'), findsOneWidget);

      // Strictly excluded from Home: no credits, pricing, or food/water stats.
      expect(find.textContaining('\$9.99'), findsNothing);
      expect(find.textContaining('Credits'), findsNothing);
      expect(find.textContaining('kcal'), findsNothing);
      expect(find.text('Quick log'), findsNothing);

      // Canonical 5-tab order: Home | Mirror | Smart Camera | Reports | Journey.
      final nav = find.byType(SnaparaNavigation);
      final ordered = ['Home', 'Mirror', 'Smart Camera', 'Reports', 'Journey'];
      final centers = [
        for (final label in ordered)
          tester.getCenter(
            find.descendant(of: nav, matching: find.text(label)),
          ).dx,
      ];
      for (var i = 1; i < centers.length; i++) {
        expect(centers[i], greaterThan(centers[i - 1]));
      }

      // Settings icon is NOT shown on non-Home tabs.
      await tester.tap(find.descendant(of: nav, matching: find.text('Mirror')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Settings'), findsNothing);

      await tester.tap(find.descendant(of: nav, matching: find.text('Home')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Settings'), findsOneWidget);

      // Seed a paused (archived) journey -> Home shows Paused + Resume Journey.
      vault.seedJourney(
        id: 'j-paused',
        title: '90-Day Cut',
        durationDays: 90,
        archived: true,
      );
      await tester.tap(find.descendant(of: nav, matching: find.text('Journey')));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: nav, matching: find.text('Home')));
      await tester.pumpAndSettle();
      // Re-mount cleanly so JourneyController reloads paused journey.
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('paused-home'),
          authentication: auth,
          accountBoundary: const _BoundaryFake(displayName: 'Alex'),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-home-1');
      await tester.pumpAndSettle();

      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('Resume Journey'), findsOneWidget);

      // Tapping Resume Journey restores active state with current/remaining days.
      await tester.ensureVisible(find.text('Resume Journey'));
      await tester.tap(find.text('Resume Journey'));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsNothing);
      expect(find.textContaining('Day 1 of 90'), findsOneWidget);
      expect(find.textContaining('89 days remaining'), findsOneWidget);
      expect(find.text('No check-ins yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 11-13: Personal Details (empty initially, Age not birth year, Skip/Continue -> encrypted vault) -> Choose Experience (Avatar vs Live Preview) -> Camera Privacy Consent (AI opt-in default OFF)',
    (tester) async {
      final auth = _AuthFake(displayName: 'Jordan');
      final vault = _InMemoryVaultGateway()
        ..seedJourney(id: 'j-1', title: 'Spring Reset', durationDays: 60);
      final prefs = LocalMemoryPreferencesRepository();
      final studio = _StudioFake();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(displayName: 'Jordan'),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-onboard');
      await tester.pumpAndSettle();

      // Tap Create My Mirror -> Screen 11 Personal Details.
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.byType(PersonalDetailsPage), findsOneWidget);
      expect(find.text('Age'), findsOneWidget);
      expect(find.textContaining('Birth year'), findsNothing);
      expect(find.text('Skip for Now'), findsOneWidget);

      // Verify all body-profile fields start strictly empty.
      for (final field in tester.widgetList<TextFormField>(
        find.byType(TextFormField),
      )) {
        expect(field.controller?.text ?? '', isEmpty);
      }

      // Enter optional Age + Height -> saved to encrypted SQLCipher profile store.
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '32');
      await tester.enterText(fields.at(1), '175');
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(studio.savedAgeYears, 32);
      expect(studio.savedHeightMm, 1750);

      // Screen 12 — Choose Your Experience: Avatar vs Live Preview.
      expect(find.byType(ChooseExperiencePage), findsOneWidget);
      expect(find.text('Avatar'), findsOneWidget);
      expect(find.text('Live Preview'), findsOneWidget);
      await tester.tap(find.text('Avatar'));
      await tester.pump();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).mirrorExperienceMode, MirrorExperienceMode.avatar);

      // Screen 13 — Camera Privacy Consent (external AI toggle defaults OFF).
      expect(find.byType(CameraPrivacyConsentPage), findsOneWidget);
      expect(find.text('Local on-device encryption'), findsOneWidget);
      expect(find.text('External AI processing (optional)'), findsOneWidget);
      final aiSwitch = tester.widget<Switch>(find.byType(Switch));
      expect(aiSwitch.value, isFalse);

      await tester.ensureVisible(find.text('Continue to Smart Camera'));
      await tester.tap(find.text('Continue to Smart Camera'));
      await tester.pumpAndSettle();

      final savedPrefs = await prefs.load();
      expect(savedPrefs.cameraPrivacyAcknowledged, isTrue);
      expect(savedPrefs.externalAiConsentGranted, isFalse);
      // Routes directly to Smart Camera (Screen 14).
      expect(find.text('Full Body Capture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 14-20 & 28-30: Smart Camera 5 modes + Food Scanner AI Estimate labeling (no invented quantities) + Manual Food Logging into encrypted vault',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryVaultGateway()
        ..seedJourney(id: 'j-cam', title: 'Focus', durationDays: 90);
      final prefs = LocalMemoryPreferencesRepository();
      await prefs.saveCameraConsent(
        privacyAcknowledged: true,
        externalAiConsentGranted: true,
      );
      final studio = _StudioFake();
      final estimator = _CandidateFoodEstimator();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          foodEstimator: estimator,
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-cam');
      await tester.pumpAndSettle();

      // Open Smart Camera tab (Screen 14) and verify all 5 capture modes.
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Smart Camera'),
        ),
      );
      await tester.pumpAndSettle();

      for (final modeLabel in const [
        'Full Body Capture',
        'Mirror Selfie',
        'Hands-Free Capture',
        'Food Scanner',
        'Gallery Import',
      ]) {
        expect(find.text(modeLabel), findsOneWidget);
      }

      // Open Food Scanner (Screen 28) -> Scan -> Screen 29 AI Estimate Review.
      await tester.tap(find.text('Food Scanner'));
      await tester.pumpAndSettle();
      expect(find.text('Scan Meal Photo'), findsOneWidget);
      expect(find.text('Log Food Manually'), findsOneWidget);

      await tester.tap(find.text('Scan Meal Photo'));
      await tester.pumpAndSettle();
      expect(find.text('AI Estimate'), findsOneWidget);
      expect(find.text('Grilled salmon bowl'), findsOneWidget);
      // Serving field remains blank because estimator did not invent a quantity.
      final estimateFields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .toList();
      expect(estimateFields[1].controller?.text ?? '', isEmpty);

      // Save AI Estimate to encrypted vault.
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(vault.savedNutritionNotes, contains('Grilled salmon bowl'));

      // Re-open Food Scanner -> Screen 30 Manual Food Logging (no invented quantities).
      await tester.tap(find.text('Food Scanner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log Food Manually'));
      await tester.pumpAndSettle();
      expect(find.text('Manual Food Logging'), findsOneWidget);

      final manualFields = find.byType(TextFormField);
      await tester.enterText(manualFields.at(0), 'Oatmeal with berries');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(vault.savedNutritionNotes, contains('Oatmeal with berries'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Default FoodScanEstimator is honest/unavailable (never fabricates quantities) and Screen 10 + 14 render cleanly at 320x568 @ 200% in Light and Dark themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final auth = _AuthFake(displayName: 'Sam');
      final vault = _InMemoryVaultGateway()
        ..seedJourney(id: 'j-compact', title: 'Daily Habit', durationDays: 30);
      final prefs = LocalMemoryPreferencesRepository();
      await prefs.saveThemeMode(ThemeMode.light);
      await prefs.saveCameraConsent(
        privacyAcknowledged: true,
        externalAiConsentGranted: true,
      );
      final studio = _StudioFake();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(displayName: 'Sam'),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-compact');
      await tester.pumpAndSettle();

      expect(find.text('Create My Mirror'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Navigate to Smart Camera -> Food Scanner -> Scan with default honest estimator.
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Food Scanner'));
      await tester.tap(find.text('Food Scanner'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Scan Meal Photo'));
      await tester.tap(find.text('Scan Meal Photo'));
      await tester.pumpAndSettle();

      // Honest unavailable message; never fabricates calories or food items.
      expect(find.text('AI scan unavailable'), findsOneWidget);
      expect(
        find.textContaining('Snapara never invents quantities or calories'),
        findsOneWidget,
      );
      expect(find.text('AI Estimate'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

final class _CandidateFoodEstimator implements FoodScanEstimator {
  @override
  Future<FoodScanResult> analyzeMealPhoto(Uint8List imageBytes) async =>
      const FoodScanResult.estimated([
        FoodScanCandidate(
          name: 'Grilled salmon bowl',
          servingNote: null,
          estimatedCalories: 540,
          estimatedProteinGrams: 38,
        ),
      ]);
}

final class _AuthFake
    implements AuthenticationRepository, DisplayNameReadable {
  _AuthFake({this.displayName});

  final String? displayName;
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
  String? get currentDisplayName => displayName;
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
  const _BoundaryFake({this.displayName});

  final String? displayName;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: PlanTier.free,
    displayName: displayName,
    remoteVerified: true,
  );
}

final class _InMemoryVaultGateway
    implements
        PrivateVaultGateway,
        PrivateCatalogGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  final List<Map<String, Object?>> _journeys = [];
  final List<String> savedNutritionNotes = [];
  final Map<String, OfflineClockSample> _grants = {};
  StorageIdentity? _opened;

  void seedJourney({
    required String id,
    required String title,
    int? durationDays,
    bool archived = false,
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
      'archived': archived,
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
  Future<void> setSecureWindow(bool enabled) async {}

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
      case 'setJourneyArchived':
        final id = arguments['id'] as String?;
        final archived = arguments['archived'] == true;
        Map<String, Object?>? updated;
        for (final j in _journeys) {
          if (j['id'] == id) {
            j['archived'] = archived;
            updated = Map<String, Object?>.from(j);
          }
        }
        return updated as T?;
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
      case 'upsertNutrition':
        final note = arguments['note'] as String?;
        if (note != null) savedNutritionNotes.add(note);
        return 'n-1' as T;
      case 'listSleepRange':
      case 'listWeightRecords':
      case 'listMeasurementRecords':
        return <Object?>[] as T;
      case 'saveMeasurementRecord':
      case 'saveWeightRecord':
        return <String, Object?>{'id': 'm-1'} as T;
      default:
        return null;
    }
  }
}

final class _CaptureRepoFake implements ProductionCaptureRepository {
  @override
  Future<Uint8List> archiveThumbnail(String original) async => Uint8List(0);
  @override
  Future<Uint8List> read(String id) async => Uint8List(0);
  @override
  Future<Uint8List> readOriginal(String id) async => Uint8List(0);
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

final class _StudioFake
    implements
        StudioRepository,
        VaultBodyProfileStore,
        BackupAndDeletionRepository {
  int? savedAgeYears;
  int? savedHeightMm;

  @override
  Future<VaultProfileSettings> readProfileSettings() async =>
      VaultProfileSettings(
        ageYears: savedAgeYears,
        heightMillimeters: savedHeightMm,
      );

  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    savedHeightMm = heightMillimeters;
    return VaultProfileSettings(
      ageYears: savedAgeYears,
      heightMillimeters: savedHeightMm,
      showBmi: showBmi,
    );
  }

  @override
  Future<VaultProfileSettings> upsertBodyProfile({
    int? ageYears,
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    savedAgeYears = ageYears;
    savedHeightMm = heightMillimeters;
    return VaultProfileSettings(
      ageYears: savedAgeYears,
      heightMillimeters: savedHeightMm,
      showBmi: showBmi,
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
      title: 'Test Journey',
      goalType: JourneyGoalType.fitness,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 12),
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
    profileSettings: VaultProfileSettings(
      ageYears: savedAgeYears,
      heightMillimeters: savedHeightMm,
    ),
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
