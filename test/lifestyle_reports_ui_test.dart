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
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';

void main() {
  testWidgets(
    'Lifestyle grouped cards & summaries and Reports 7d/30d/90d/All, Cinematic/Reveal/Minimal, Export MP4, Create PDF, and Share Card work end-to-end',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _LifestyleReportsGateway();
      final prefs = LocalMemoryPreferencesRepository();
      final captureRepo = _FakeCaptureRepo()
        ..seed(
          CapturedPhoto(
            id: 'p1',
            sha256: 's1',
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
            sha256: 's2',
            byteCount: 68,
            takenAt: DateTime.utc(2026, 6, 12, 9),
            pose: CapturePose.front,
            orientation: 0,
            journey: 'j1',
          ),
        );
      final studioRepo = _FakeStudioRepo(photos: captureRepo.photos);
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryRepo(plan: PlanTier.free),
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
          studioRepository: studioRepo,
        ),
      );
      auth.emit('uid-life-rep');
      await tester.pumpAndSettle();

      // 1. Journey -> Lifestyle grouped cards + daily metrics + neutral disclaimer.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lifestyle').last);
      await tester.pumpAndSettle();
      expect(find.text('Nutrition'), findsOneWidget);
      expect(find.text('520 kcal'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
      expect(find.text('7 h 30 min'), findsWidgets);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('45 min'), findsWidgets);
      expect(find.text('Habits & notes'), findsOneWidget);
      expect(find.text('0 / 1'), findsWidgets);
      expect(
        find.text('For personal tracking only. Not medical advice.'),
        findsOneWidget,
      );

      // Toggle habit completion -> updates card ratio cleanly.
      await tester.ensureVisible(find.text('Stretch'));
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsWidgets);

      // 2. Reports tab: Daily | Weekly | Monthly | Custom, Cinematic | Reveal | Minimal, Export MP4, Create PDF, Share Card.
      await tester.tap(find.text('Reports').last);
      await tester.pumpAndSettle();

      for (final label in [
        'Daily',
        'Weekly',
        'Monthly',
        'Custom',
        'AutoMovie',
        'Cinematic',
        'Reveal',
        'Minimal',
        'Export MP4',
        'PDF Report',
        'Create PDF',
        'Share Card',
        'Generate Share Card',
      ]) {
        expect(find.text(label), findsWidgets);
      }
      expect(
        find.textContaining('Free: Watermark · Pro: Full export'),
        findsOneWidget,
      );
      expect(
        find.textContaining('\$9.99/month or \$39.99/year'),
        findsOneWidget,
      );

      // Switch AutoMovie style to Reveal and export MP4 directly.
      await tester.ensureVisible(find.text('Reveal'));
      await tester.tap(find.text('Reveal'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Export MP4'));
      await tester.tap(find.text('Export MP4'));
      await tester.pumpAndSettle();
      expect(studioRepo.lastMovieStyle, StudioStyle.social);
      expect(studioRepo.lastWatermark, isTrue);
      expect(find.text('Share file'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Create PDF directly.
      await tester.ensureVisible(find.text('Create PDF'));
      await tester.tap(find.text('Create PDF'));
      await tester.pumpAndSettle();
      expect(studioRepo.pdfExportCount, 1);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Configure Face Mask pill -> Blur -> Generate Share Card.
      await tester.ensureVisible(find.text('Face Mask:'));
      await tester.tap(find.text('Face Mask:'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blur face'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Blur'), findsOneWidget);
      await tester.ensureVisible(find.text('Generate Share Card'));
      await tester.tap(find.text('Generate Share Card'));
      await tester.pumpAndSettle();
      expect(studioRepo.shareCardCount, 1);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Lifestyle & Reports preserve >=48dp targets with zero overflow at 320x568 @ 200% scale in Dark & Light themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final themeMode in [ThemeMode.dark, ThemeMode.light]) {
        final auth = _FakeAuthRepo();
        final gateway = _LifestyleReportsGateway();
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveThemeMode(themeMode);
        final captureRepo = _FakeCaptureRepo()
          ..seed(
            CapturedPhoto(
              id: 'p1',
              sha256: 's1',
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
              sha256: 's2',
              byteCount: 68,
              takenAt: DateTime.utc(2026, 6, 12, 9),
              pose: CapturePose.front,
              orientation: 0,
              journey: 'j1',
            ),
          );
        final studioRepo = _FakeStudioRepo(photos: captureRepo.photos);
        addTearDown(auth.close);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MyApp(
              key: ValueKey('life-rep-200-$themeMode'),
              authentication: auth,
              accountBoundary: const _BoundaryRepo(plan: PlanTier.pro),
              preferences: prefs,
              vaultGateway: gateway,
              captureRepository: captureRepo,
              studioRepository: studioRepo,
            ),
          ),
        );
        auth.emit('uid-scale-$themeMode');
        await tester.pumpAndSettle();

        // Compact nav -> Journey -> Lifestyle.
        await tester.tap(
          find.descendant(
            of: find.byType(SnaparaNavigation),
            matching: find.text('Home'),
          ),
        );
        await tester.pumpAndSettle();
        final journeySheetRow = find.text('Journey').last;
        await tester.ensureVisible(journeySheetRow);
        await tester.tap(journeySheetRow);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Lifestyle'));
        await tester.tap(find.text('Lifestyle'));
        await tester.pumpAndSettle();
        expect(find.text('Nutrition'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Compact nav -> Reports.
        await tester.tap(
          find.descendant(
            of: find.byType(SnaparaNavigation),
            matching: find.text('Journey'),
          ),
        );
        await tester.pumpAndSettle();
        final reportsSheetRow = find.text('Reports').last;
        await tester.ensureVisible(reportsSheetRow);
        await tester.tap(reportsSheetRow);
        await tester.pumpAndSettle();

        for (final label in ['Export MP4', 'Create PDF', 'Generate Share Card']) {
          final target = find.text(label);
          await tester.ensureVisible(target);
          final size = tester.getSize(
            find.ancestor(of: target, matching: find.byType(InkWell)).first,
          );
          expect(size.height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('all 6 supported locales render Reports copy cleanly', (
    tester,
  ) async {
    final expectedPdfTitles = <Locale, String>{
      const Locale('en'): 'PDF Report',
      const Locale('es'): 'Informe PDF',
      const Locale('th'): 'รายงาน PDF',
      const Locale('id'): 'Laporan PDF',
      const Locale('vi'): 'Báo Cáo PDF',
      const Locale('pt', 'BR'): 'Relatório PDF',
    };

    for (final entry in expectedPdfTitles.entries) {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [entry.key];
      addTearDown(dispatcher.clearLocalesTestValue);

      final auth = _FakeAuthRepo();
      final gateway = _LifestyleReportsGateway();
      final captureRepo = _FakeCaptureRepo()
        ..seed(
          CapturedPhoto(
            id: 'p1',
            sha256: 's1',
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
            sha256: 's2',
            byteCount: 68,
            takenAt: DateTime.utc(2026, 6, 12, 9),
            pose: CapturePose.front,
            orientation: 0,
            journey: 'j1',
          ),
        );
      final studioRepo = _FakeStudioRepo(photos: captureRepo.photos);
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          key: ValueKey('loc-rep-${entry.key.toLanguageTag()}'),
          authentication: auth,
          accountBoundary: const _BoundaryRepo(plan: PlanTier.free),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: gateway,
          captureRepository: captureRepo,
          studioRepository: studioRepo,
        ),
      );
      auth.emit('uid-loc-${entry.key.languageCode}');
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.insert_chart_outlined_rounded));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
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

final class _FakeCaptureRepo implements ProductionCaptureRepository {
  final List<CapturedPhoto> photos = [];
  static final Uint8List _oneByOnePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  void seed(CapturedPhoto p) => photos.add(p);

  @override
  Future<Uint8List> archiveThumbnail(String original) async => _oneByOnePng;

  @override
  Future<void> close() async {}

  @override
  Future<void> discard(NativePhoto photo) async {}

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

final class _LifestyleReportsGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};
  int _habitCompleted = 0;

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
      bootSession: 4,
      elapsed: const Duration(hours: 2),
      wallTime: DateTime.utc(2026, 6, 12, 9),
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
    timelineEntryCount: 4,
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
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    switch (method) {
      case 'loadWorkspaceOverview':
        return {
          'uid': opened!.account,
          'localVaultReady': true,
          'journeyCount': 1,
          'photoCount': 2,
          'timelineEntryCount': 4,
        } as T;
      case 'listJourneys':
        return [_journey] as T;
      case 'loadTodaySummary':
        return {
          'journey': _journey,
          'events': const [],
          'photoCount': 2,
          'activeDays': 2,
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
              'proteinTenthsG': 320,
              'note': 'Oats & berries',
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
          'activities': [
            {
              'id': 'a1',
              'journeyId': 'j1',
              'loggedAt': nowMs,
              'activityType': 'walk',
              'durationMinutes': 45,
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
              'completedToday': _habitCompleted,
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
      case 'upsertHabitLog':
        _habitCompleted = (arguments['completedCount']! as num).toInt();
        return null;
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

final class _FakeStudioRepo implements StudioRepository {
  _FakeStudioRepo({required this.photos});

  final List<CapturedPhoto> photos;
  final List<SavedStudioProject> projects = [];
  StudioStyle? lastMovieStyle;
  bool? lastWatermark;
  int pdfExportCount = 0;
  int shareCardCount = 0;
  VaultProfileSettings _profile = const VaultProfileSettings(
    heightMillimeters: null,
    showBmi: false,
    updatedAtMs: 0,
  );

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
    photos: pose == null ? photos : photos.where((p) => p.pose == pose).toList(),
    activeDays: photos.length,
    weights: includeWeight
        ? [
            WeightRecord(
              id: 'w1',
              journeyId: journeyId,
              recordedAt: DateTime.utc(2026, 6, 1),
              weightGrams: 74200,
            ),
            WeightRecord(
              id: 'w2',
              journeyId: journeyId,
              recordedAt: DateTime.utc(2026, 6, 12),
              weightGrams: 72400,
            ),
          ]
        : const [],
    measurements: const [],
    nutritionCount: 1,
    sleepCount: 1,
    activityCount: 1,
    habitCompletedCount: 1,
    profileSettings: _profile,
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
  Future<void> deleteSavedProject(String id) async =>
      projects.removeWhere((p) => p.id == id);

  @override
  Future<VaultProfileSettings> readProfileSettings() async => _profile;

  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    _profile = VaultProfileSettings(
      heightMillimeters: heightMillimeters,
      showBmi: showBmi,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    return _profile;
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
    lastMovieStyle = style;
    lastWatermark = watermark;
    return GeneratedExportArtifact(
      ticket: 'automovie.mp4',
      byteCount: 128000,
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
  }) async {
    pdfExportCount++;
    return const GeneratedExportArtifact(
      ticket: 'report.pdf',
      byteCount: 24576,
      mimeType: 'application/pdf',
    );
  }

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
      ticket: 'card.png',
      byteCount: 65536,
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
}
