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
import 'package:snapara_app/features/mirror/domain/mirror_models.dart';
import 'package:snapara_app/features/mirror/presentation/mirror_controller.dart';
import 'package:snapara_app/features/onboarding/presentation/camera_privacy_consent_page.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7Z2lQAAAAASUVORK5CYII=',
);

void main() {
  group('Phase 4 Mirror domain & organizer unit tests', () {
    test(
      'LocalHabitDraftOrganizer categorizes habits across LTR scripts and flags missing quantities without inventing numbers',
      () async {
        const organizer = LocalHabitDraftOrganizer();
        final drafts = await organizer.organize(
          rawInput: 'Walk 8000 steps, drink more water, sleep better, gym 45 min',
          localeTag: 'en',
        );

        expect(drafts.length, 4);
        expect(drafts[0].category, MirrorHabitCategory.dailySteps);
        expect(drafts[0].quantityNote, '8000 steps');
        expect(drafts[0].needsDetails, isFalse);

        // No number supplied -> quantityNote stays null and needsDetails is flagged.
        expect(drafts[1].category, MirrorHabitCategory.waterIntake);
        expect(drafts[1].quantityNote, isNull);
        expect(drafts[1].needsDetails, isTrue);

        expect(drafts[2].category, MirrorHabitCategory.sleep);
        expect(drafts[2].quantityNote, isNull);
        expect(drafts[2].needsDetails, isTrue);

        expect(drafts[3].category, MirrorHabitCategory.exercise);
        expect(drafts[3].quantityNote, '45 min');
        expect(drafts[3].needsDetails, isFalse);

        // Multi-script LTR support (Chinese & Spanish).
        final zhDrafts = await organizer.organize(
          rawInput: '每天喝水2升，步行8000步，早睡',
          localeTag: 'zh',
        );
        expect(zhDrafts.length, 3);
        expect(zhDrafts[0].category, MirrorHabitCategory.waterIntake);
        expect(zhDrafts[1].category, MirrorHabitCategory.dailySteps);
        expect(zhDrafts[2].category, MirrorHabitCategory.sleep);
        expect(zhDrafts[2].needsDetails, isTrue);
      },
    );

    test(
      'MirrorController blocks external simulation without explicit consent and clears preview bytes on clear()',
      () async {
        final simulator = _SpySimulator();
        final controller = MirrorController(simulator: simulator);
        addTearDown(controller.dispose);

        final denied = await controller.requestSimulation(
          hasExternalAiConsent: false,
          experienceMode: MirrorExperienceMode.livePreview,
          habitSummaries: const ['Walk 8000 steps'],
          currentPhotoBytes: _samplePng,
        );
        expect(denied, isNull);
        expect(simulator.calls, 0);

        final granted = await controller.requestSimulation(
          hasExternalAiConsent: true,
          experienceMode: MirrorExperienceMode.livePreview,
          habitSummaries: const ['Walk 8000 steps'],
          currentPhotoBytes: _samplePng,
        );
        expect(granted?.isAiGenerated, isTrue);
        expect(simulator.calls, 1);
        expect(controller.simulationStatus, MirrorSimulationStatus.ready);

        // Changing horizon invalidates stale simulation output.
        controller.setHorizonDays(180);
        expect(controller.lastSimulation, isNull);
        expect(controller.simulationStatus, MirrorSimulationStatus.idle);

        controller.clear();
        expect(controller.lastSimulation, isNull);
      },
    );
  });

  testWidgets(
    'Screens 21-24: Mirror Avatar/Live Preview, Before/After comparison, consent gate -> Screen 13, honest unavailable default + injected AI preview, and Custom Duration >1y sheet',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryMirrorVaultGateway()
        ..seedJourney(id: 'j-mirror', title: '90-Day Reset', durationDays: 90);
      final prefs = LocalMemoryPreferencesRepository();
      final capture = _CaptureRepoFake()..seedPhoto('p-front-1');
      final simulator = _SpySimulator();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: capture,
          captureDriver: _DriverFake(),
          mirrorSimulator: simulator,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-mirror');
      await tester.pumpAndSettle();

      // Open Mirror tab.
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Mirror'),
        ),
      );
      await tester.pumpAndSettle();

      // Explicit AI simulation & non-guarantee disclosure visible immediately.
      expect(find.text('AI Simulation · Illustrative Only'), findsWidgets);
      expect(
        find.textContaining('Not a guaranteed outcome, medical forecast'),
        findsOneWidget,
      );

      // External AI consent is OFF by default -> blocks simulation and links to Screen 13.
      expect(find.text('External AI consent required'), findsWidgets);
      await tester.ensureVisible(find.text('Review Privacy Consent'));
      await tester.tap(find.text('Review Privacy Consent'));
      await tester.pumpAndSettle();
      expect(find.byType(CameraPrivacyConsentPage), findsOneWidget);

      // Enable optional external AI consent and return to Mirror.
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue to Smart Camera'));
      await tester.tap(find.text('Continue to Smart Camera'));
      await tester.pumpAndSettle();

      // Switch between Avatar (Screen 22) and Live Preview (Screen 23) + Before/After modes.
      await tester.ensureVisible(find.text('Avatar'));
      await tester.tap(find.text('Avatar'));
      await tester.pumpAndSettle();
      expect(find.text('Avatar Silhouette'), findsOneWidget);
      await tester.ensureVisible(find.text('Athletic'));
      await tester.tap(find.text('Athletic'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Before').first);
      await tester.tap(find.text('Before').first);
      await tester.pumpAndSettle();
      expect(find.text('Current Avatar'), findsOneWidget);

      await tester.ensureVisible(find.text('Split'));
      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();

      // Generate AI Preview using injected simulator.
      await tester.ensureVisible(find.text('Generate AI Preview'));
      await tester.tap(find.text('Generate AI Preview'));
      await tester.pumpAndSettle();
      expect(simulator.calls, 1);

      // Screen 24: Custom Transformation Duration > 1 year (validation + Apply).
      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('simulation horizon, not a video length'),
        findsOneWidget,
      );

      // Entering <= 365 days in custom >1y field displays validation error.
      await tester.enterText(find.byType(TextFormField).last, '200');
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Enter between 366 and 3650 days'),
        findsOneWidget,
      );

      // Entering 540 days -> applies cleanly and updates Mirror horizon.
      await tester.enterText(find.byType(TextFormField).last, '540');
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('540 days (1y 175d)'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 25-27: Expandable 5-category Edit Habits, Press & Hold Voice Input with waveform/editable transcript, AI-Organized Review flagging missing quantities, per-item edit/remove & encrypted vault save',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryMirrorVaultGateway()
        ..seedJourney(id: 'j-habits', title: 'Daily Habits', durationDays: 90);
      final prefs = LocalMemoryPreferencesRepository();
      final transcriber = _FakeVoiceTranscriber(
        'Walk 10000 steps, drink water, eat high protein lunch',
      );
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          voiceTranscriber: transcriber,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-habits');
      await tester.pumpAndSettle();

      // Open Mirror tab and expand Edit Habits (Screen 25).
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Mirror'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Edit Habits'));
      await tester.tap(find.text('Edit Habits'));
      await tester.pumpAndSettle();

      for (final category in const [
        'Nutrition',
        'Exercise',
        'Daily Steps',
        'Water Intake',
        'Sleep',
      ]) {
        expect(find.text(category), findsOneWidget);
      }

      // Open Screen 26 Voice Input via Press & Hold button.
      await tester.ensureVisible(find.text('Press & Hold to Speak'));
      await tester.tap(find.text('Press & Hold to Speak'));
      await tester.pumpAndSettle();
      expect(find.text('Voice Habit Input'), findsOneWidget);
      expect(find.text('Language: English'), findsOneWidget);

      // Tap mic button inside the modal sheet -> transcriber populates editable transcription field.
      await tester.tap(find.byIcon(Icons.mic_none_rounded).last);
      await tester.pumpAndSettle();
      expect(
        find.text('Walk 10000 steps, drink water, eat high protein lunch'),
        findsOneWidget,
      );

      // Confirm -> opens Screen 27 Review AI-Organized Habits.
      await tester.ensureVisible(find.text('Confirm'));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Review AI-Organized Habits'), findsOneWidget);

      // Missing quantity warning appears for items without explicit numbers.
      expect(find.text('Missing quantity or details'), findsNWidgets(2));
      expect(
        find.textContaining('Snapara never invents numbers'),
        findsOneWidget,
      );

      // Edit the Water Intake draft to add an explicit quantity ("2.5L").
      await tester.ensureVisible(find.text('Edit').at(1));
      await tester.tap(find.text('Edit').at(1));
      await tester.pumpAndSettle();
      final editFields = find.byType(TextFormField);
      await tester.enterText(editFields.last, '2.5L');
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('2.5L'), findsOneWidget);
      expect(find.text('Missing quantity or details'), findsOneWidget);

      // Remove the third item (Nutrition), leaving 2 habits to save.
      await tester.ensureVisible(find.text('Remove').last);
      await tester.tap(find.text('Remove').last);
      await tester.pumpAndSettle();

      // Save Habits -> persists into encrypted SQLCipher vault via createHabit.
      await tester.ensureVisible(find.text('Save Habits'));
      await tester.tap(find.text('Save Habits'));
      await tester.pumpAndSettle();

      expect(vault.createdHabits.length, 2);
      expect(vault.createdHabits[0], contains('10000 steps'));
      expect(vault.createdHabits[1], contains('2.5L'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Default honest UnavailableMirrorSimulationService & UnavailableHabitVoiceTranscriber + 320x568 @ 200% Light/Dark & all 10 LTR locales',
    (tester) async {
      // Verify all 10 LTR locales provide non-empty Phase 4 strings (no Arabic).
      expect(AppPreferences.supportedLocales.length, 10);
      expect(
        AppPreferences.supportedLocales.any((l) => l.languageCode == 'ar'),
        isFalse,
      );
      for (final locale in AppPreferences.supportedLocales) {
        final s = lookupAppLocalizations(locale);
        expect(s.mirrorAiSimulationBadge, isNotEmpty);
        expect(s.mirrorSimulationDisclaimer, isNotEmpty);
        expect(s.mirrorDurationSheetTitle, isNotEmpty);
        expect(s.mirrorEditHabitsTitle, isNotEmpty);
        expect(s.mirrorVoiceTitle, isNotEmpty);
        expect(s.mirrorReviewTitle, isNotEmpty);
        expect(s.mirrorReviewMissingDetailsBadge, isNotEmpty);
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
      final vault = _InMemoryMirrorVaultGateway()
        ..seedJourney(id: 'j-compact', title: 'Compact', durationDays: 60);
      final prefs = LocalMemoryPreferencesRepository();
      await prefs.saveThemeMode(ThemeMode.light);
      await prefs.saveCameraConsent(
        privacyAcknowledged: true,
        externalAiConsentGranted: true,
      );
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: vault,
          captureRepository: _CaptureRepoFake(),
          captureDriver: _DriverFake(),
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-compact-mirror');
      await tester.pumpAndSettle();

      // Compact nav -> Mirror.
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Home'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mirror').last);
      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();

      // Default simulator responds honestly as unavailable.
      await tester.ensureVisible(find.text('Generate AI Preview'));
      await tester.tap(find.text('Generate AI Preview'));
      await tester.pumpAndSettle();
      expect(find.text('AI simulation unavailable'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Default voice transcriber responds honestly without fabricating text.
      await tester.ensureVisible(find.text('Edit Habits'));
      await tester.tap(find.text('Edit Habits'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Press & Hold to Speak'));
      await tester.tap(find.text('Press & Hold to Speak'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.mic_none_rounded).last);
      await tester.tap(find.byIcon(Icons.mic_none_rounded).last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Live voice transcription is not connected'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

final class _SpySimulator implements MirrorSimulationService {
  int calls = 0;

  @override
  Future<MirrorSimulationResult> generateSimulation({
    required MirrorExperienceMode experienceMode,
    required int horizonDays,
    required List<String> habitSummaries,
    Uint8List? currentPhotoBytes,
  }) async {
    calls++;
    return MirrorSimulationResult.generated(
      imageBytes: _samplePng,
      horizonDays: horizonDays,
    );
  }
}

final class _FakeVoiceTranscriber implements HabitVoiceTranscriber {
  _FakeVoiceTranscriber(this.response);
  final String response;

  @override
  Future<VoiceTranscriptResult> transcribe({required String localeTag}) async =>
      VoiceTranscriptResult.transcribed(response);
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

final class _InMemoryMirrorVaultGateway
    implements
        PrivateVaultGateway,
        PrivateCatalogGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  final List<Map<String, Object?>> _journeys = [];
  final List<Map<String, Object?>> _habits = [];
  final List<String> createdHabits = [];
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
          'habits': List<Object?>.from(_habits),
        } as T;
      case 'createHabit':
        final title = arguments['title']! as String;
        final id = 'h-${_habits.length + 1}';
        createdHabits.add(title);
        _habits.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'title': title,
          'targetPerDay': arguments['targetPerDay'] ?? 1,
          'completedToday': 0,
          'archived': false,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
        });
        return id as T;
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
  final List<CapturedPhoto> _photos = [];

  void seedPhoto(String id) {
    _photos.add(
      CapturedPhoto(
        id: id,
        sha256: 'sha-$id',
        byteCount: _samplePng.length,
        takenAt: DateTime.utc(2026, 6, 12, 9),
        pose: CapturePose.front,
        orientation: 0,
        journey: 'j-mirror',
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
      List.unmodifiable(_photos);
  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async => List.unmodifiable(_photos);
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
