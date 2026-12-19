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
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/reports_controller.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/features/videos/domain/transformation_video.dart';
import 'package:snapara_app/features/videos/presentation/transformation_video_controller.dart';
import 'package:snapara_app/features/workspace/presentation/localized_domain_labels.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7Z2lQAAAAASUVORK5CYII=',
);

CapturedPhoto _photo(String id, DateTime takenAt) => CapturedPhoto(
  id: id,
  sha256: 'sha-$id',
  byteCount: _samplePng.length,
  takenAt: takenAt,
  pose: CapturePose.front,
  orientation: 0,
  journey: 'j-p6',
);

void main() {
  group('Phase 6 Transformation Videos & Credits unit tests', () {
    test(
      'TransformationVideoRecord clamps duration <= 60s and uses single coverPhotoId',
      () {
        final project = SavedStudioProject(
          id: 'vid-1',
          journeyId: 'j-p6',
          kind: StudioProjectKind.automovie,
          title: 'Summer Cut',
          configJson: jsonEncode({
            'targetDurationSeconds': 120,
            'coverPhotoId': 'p-2',
            'frameIds': [
              {'id': 'p-1', 'included': true},
              {'id': 'p-2', 'included': true},
            ],
          }),
          status: StudioProjectStatus.ready,
          createdAt: DateTime.utc(2026, 6, 15),
          updatedAt: DateTime.utc(2026, 6, 15),
        );

        final record = TransformationVideoRecord.fromSavedProject(project);
        expect(record, isNotNull);
        expect(record!.durationSeconds, 60);
        expect(record.coverPhotoId, 'p-2');
        expect(record.photoIds, ['p-1', 'p-2']);
      },
    );

    test(
      'PendingRemoteCreditsRepository fails closed with 0 credits and honest pendingStoreDeployment',
      () async {
        const repo = PendingRemoteCreditsRepository();
        final bal = await repo.fetchBalance('uid-1');
        expect(bal.credits, 0);
        expect(bal.remoteVerified, isFalse);

        final res = await repo.reserveForVideo(
          uid: 'uid-1',
          requestId: 'req-1',
        );
        expect(res.outcome, CreditReservationOutcome.insufficientCredits);

        final pack = await repo.purchaseCreditPack500('uid-1');
        expect(pack.status, CreditPackPurchaseStatus.pendingStoreDeployment);
      },
    );

    test(
      'TransformationVideoController timeline remove/replace/undo & idempotent 500-credit reserve/commit/refund',
      () async {
        final credits = _FakeCreditsRepository(initialCredits: 500);
        final studio = _FakePhase6StudioRepo();
        final reports = ReportsController(studio);
        final controller = TransformationVideoController(credits: credits);
        addTearDown(() {
          reports.dispose();
          controller.dispose();
        });

        final p1 = _photo('p1', DateTime.utc(2026, 5, 1));
        final p2 = _photo('p2', DateTime.utc(2026, 5, 10));
        final p3 = _photo('p3', DateTime.utc(2026, 5, 20));
        studio.photos = [p1, p2, p3];
        await reports.load(journeyId: 'j-p6', includeWeight: false);

        controller.seedTimelineFromPhotos([p3, p1, p2]);
        expect(controller.timelinePhotos.map((p) => p.id), ['p1', 'p2', 'p3']);

        // Remove from video preserves vault originals and enables Undo.
        controller.removePhotoFromTimeline('p2');
        expect(controller.timelinePhotos.map((p) => p.id), ['p1', 'p3']);
        expect(controller.canUndo, isTrue);

        // Replace p3 with p2, then undo twice.
        controller.replaceTimelinePhoto('p3', p2);
        expect(controller.timelinePhotos.map((p) => p.id), ['p1', 'p2']);
        controller.undoTimelineEdit();
        expect(controller.timelinePhotos.map((p) => p.id), ['p1', 'p3']);
        controller.undoTimelineEdit();
        expect(controller.timelinePhotos.map((p) => p.id), ['p1', 'p2', 'p3']);

        // Render failure must refund 500 credits and never double-charge.
        await controller.refreshCredits('uid-1');
        expect(controller.availableCredits, 500);
        studio.failNextRender = true;
        final failedArtifact = await controller.createVideo(
          uid: 'uid-1',
          title: 'My Video',
          isPro: false,
          reports: reports,
          frameSpecs: [
            {'id': 'p1', 'label': 'Day 1', 'subtitle': 'May 1'},
            {'id': 'p2', 'label': 'Day 10', 'subtitle': 'May 10'},
          ],
        );
        expect(failedArtifact, isNull);
        expect(controller.stage, VideoCreationStage.failed);
        expect(controller.lastFailureRefunded, isTrue);
        expect(credits.refundCount, 1);
        expect(credits.commitCount, 0);
        expect(controller.availableCredits, 500);

        // Retry succeeds -> commits 500 credits exactly once -> balance 0.
        controller.resetStage();
        studio.failNextRender = false;
        final okArtifact = await controller.createVideo(
          uid: 'uid-1',
          title: 'My Video',
          isPro: false,
          reports: reports,
          frameSpecs: [
            {'id': 'p1', 'label': 'Day 1', 'subtitle': 'May 1'},
            {'id': 'p2', 'label': 'Day 10', 'subtitle': 'May 10'},
          ],
        );
        expect(okArtifact, isNotNull);
        expect(controller.stage, VideoCreationStage.succeeded);
        expect(credits.commitCount, 1);
        expect(controller.availableCredits, 0);
      },
    );
  });

  testWidgets(
    'Screens 39-43: Journey Overview (Resume Journey, zero credit cost), Calendar, Year/Month/Day Photo Gallery & Photo Detail',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryPhase6VaultGateway()
        ..seedJourney(
          id: 'j-p6',
          title: '90-Day Cut',
          durationDays: 90,
          archived: false,
        )
        ..seedJourney(
          id: 'j-paused',
          title: 'Paused Chapter',
          durationDays: 60,
          archived: true,
        );
      final captureRepo = _CaptureRepoFake()
        ..seedPhoto('p-may', DateTime.utc(2026, 5, 10, 12))
        ..seedPhoto('p-jun', DateTime.utc(2026, 6, 15, 12));
      final studio = _FakePhase6StudioRepo()..photos = captureRepo.photos;
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: vault,
          captureRepository: captureRepo,
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-p6');
      await tester.pumpAndSettle();

      // Navigate to Journey tab (Screen 39).
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Journey'),
        ),
      );
      await tester.pumpAndSettle();

      // Journey Overview must NEVER show 500 Credits cost.
      expect(find.textContaining('500 Credits'), findsNothing);
      expect(find.text('Photo Gallery'), findsOneWidget);
      expect(find.text('Compare Photos'), findsOneWidget);
      expect(find.text('Transformation Videos'), findsOneWidget);

      // Switch to Calendar segment (Screen 40).
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.text('Check-In Calendar'), findsOneWidget);

      // Open Photo Gallery (Screen 42): Year / Month / Day grouped + Actual Progress Photos badge.
      await tester.ensureVisible(find.text('Photo Gallery'));
      await tester.tap(find.text('Photo Gallery'));
      await tester.pumpAndSettle();

      expect(find.text('Actual Progress Photos'), findsOneWidget);
      expect(find.text('2026'), findsOneWidget);
      expect(find.text('June'), findsOneWidget);
      expect(find.text('May'), findsOneWidget);

      // Open Photo Detail (Screen 43) by tapping first photo thumbnail.
      await tester.ensureVisible(find.byType(VaultPhotoThumbnail).first);
      await tester.tap(find.byType(VaultPhotoThumbnail).first);
      await tester.pumpAndSettle();
      expect(find.text('Actual Progress Photo'), findsOneWidget);
      expect(find.text('Export Photo'), findsOneWidget);
      expect(find.text('Delete Permanently'), findsOneWidget);
    },
  );

  testWidgets(
    'Screens 44-46: Compare Photos (Before/After distinct-date selection, unaltered badge, Slider & Side-by-Side)',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryPhase6VaultGateway()
        ..seedJourney(id: 'j-p6', title: '90-Day Cut', durationDays: 90);
      final captureRepo = _CaptureRepoFake()
        ..seedPhoto('p-1', DateTime.utc(2026, 5, 1, 12))
        ..seedPhoto('p-2', DateTime.utc(2026, 6, 1, 12));
      final studio = _FakePhase6StudioRepo()..photos = captureRepo.photos;
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: vault,
          captureRepository: captureRepo,
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-p6');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Journey'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compare Photos'));
      await tester.pumpAndSettle();

      expect(find.text('Actual Progress Photos · Unaltered'), findsOneWidget);
      expect(find.textContaining('Before Photo'), findsWidgets);
      expect(find.textContaining('After Photo'), findsWidgets);

      // Switch to Side by side (Screen 45) & Slider (Screen 46).
      await tester.tap(find.text('Side by side'));
      await tester.pumpAndSettle();
      expect(find.textContaining('May 1, 2026'), findsWidgets);
      expect(find.textContaining('Jun 1, 2026'), findsWidgets);

      await tester.tap(find.text('Slider'));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsWidgets);
    },
  );

  testWidgets(
    'Screens 47-53: Video Library (single cover), Create (15s/30s/60s), Timeline Editor (Undo + preserve original), 0-Credit Preview, 500-Credit Confirmation (\$1.99 pack + refund safety) & Playback',
    (tester) async {
      final auth = _AuthFake();
      final vault = _InMemoryPhase6VaultGateway()
        ..seedJourney(id: 'j-p6', title: '90-Day Cut', durationDays: 90);
      final captureRepo = _CaptureRepoFake()
        ..seedPhoto('p-1', DateTime.utc(2026, 5, 1, 12))
        ..seedPhoto('p-2', DateTime.utc(2026, 5, 15, 12))
        ..seedPhoto('p-3', DateTime.utc(2026, 6, 1, 12));
      final studio = _FakePhase6StudioRepo()..photos = captureRepo.photos;
      final credits = _FakeCreditsRepository(
        initialCredits: 0,
        purchasePending: true,
      );
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: vault,
          captureRepository: captureRepo,
          captureDriver: _DriverFake(),
          creditsRepository: credits,
          studioRepository: studio,
          backupRepository: studio,
          observeAppLifecycle: false,
        ),
      );
      auth.emit('uid-p6');
      await tester.pumpAndSettle();

      // Open Transformation Videos Library (Screen 47) from Journey.
      await tester.tap(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text('Journey'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transformation Videos'));
      await tester.pumpAndSettle();
      expect(find.text('No transformation videos yet'), findsOneWidget);

      // Open Create Transformation Video (Screen 48).
      await tester.tap(find.text('Create Transformation Video'));
      await tester.pumpAndSettle();
      expect(find.text('15s'), findsOneWidget);
      expect(find.text('30s'), findsOneWidget);
      expect(find.text('60s'), findsOneWidget);
      expect(find.text('3 chronological photos included'), findsWidgets);

      // Select 15s duration (scroll clear of bottom dock first).
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15s'));
      await tester.pumpAndSettle();

      // Open Timeline Editor (Screen 49), remove a photo preserving original in vault, then Undo.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Timeline'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Video Timeline'), findsOneWidget);
      await tester.tap(find.text('Remove from video').first);
      await tester.pumpAndSettle();
      // Vault original still intact (3 photos in captureRepo).
      expect(captureRepo.photos.length, 3);
      // Undo restores removed photo.
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('3 chronological photos included'), findsWidgets);

      // Open Sequential Preview (Screen 50): 0 Credits deducted.
      await tester.tap(find.text('Preview Video'));
      await tester.pumpAndSettle();
      expect(find.text('Free Preview · 0 Credits'), findsWidgets);
      expect(credits.reserveCount, 0);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Open 500-Credit Confirmation (Screen 51) with 0 balance -> shows $1.99 pack & pending notice.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue to Confirmation'));
      await tester.pumpAndSettle();
      expect(find.text('500 Credits'), findsOneWidget);
      expect(find.text('Not enough credits'), findsOneWidget);
      expect(find.text('Buy 500 Credits · \$1.99'), findsOneWidget);
      await tester.tap(find.text('Buy 500 Credits · \$1.99'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No charge was made'),
        findsOneWidget,
      );

      // Simulate server-verified credit pack purchase -> balance becomes 500 Credits -> confirm & create!
      credits.purchasePending = false;
      await tester.tap(find.text('Buy 500 Credits · \$1.99'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm & Create (500 Credits)'), findsOneWidget);

      await tester.tap(find.text('Confirm & Create (500 Credits)'));
      await tester.pumpAndSettle();

      // Returns to Video Library (Screen 47) with 1 saved video showing single cover + centered play icon.
      expect(credits.commitCount, 1);
      expect(find.text('15s · Max 60s'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      // Tap saved video to open Playback (Screen 53).
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Actual chronological progress photos · Playback capped at 60s max.'),
        findsOneWidget,
      );
      expect(find.text('0:15'), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 6 accessibility: 320x568 @ 200% text scaling in Light & Dark themes and all 10 LTR locales (no Arabic)',
    (tester) async {
      expect(AppPreferences.supportedLocales.length, 10);
      expect(
        AppPreferences.supportedLocales.any((l) => l.languageCode == 'ar'),
        isFalse,
      );
      for (final locale in AppPreferences.supportedLocales) {
        final s = await AppLocalizations.delegate.load(locale);
        expect(s.videosLibraryTitle, isNotEmpty);
        expect(s.videosConfirmCostValue, isNotEmpty);
        expect(s.journeySegmentCalendar, isNotEmpty);
      }

      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final auth = _AuthFake();
        final vault = _InMemoryPhase6VaultGateway()
          ..seedJourney(id: 'j-p6', title: '90-Day Cut', durationDays: 90);
        final captureRepo = _CaptureRepoFake()
          ..seedPhoto('p-1', DateTime.utc(2026, 5, 1, 12))
          ..seedPhoto('p-2', DateTime.utc(2026, 6, 1, 12));
        final studio = _FakePhase6StudioRepo()..photos = captureRepo.photos;
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveThemeMode(mode);
        addTearDown(auth.close);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MyApp(
              authentication: auth,
              accountBoundary: const _BoundaryFake(),
              preferences: prefs,
              vaultGateway: vault,
              captureRepository: captureRepo,
              captureDriver: _DriverFake(),
              studioRepository: studio,
              backupRepository: studio,
              observeAppLifecycle: false,
            ),
          ),
        );
        auth.emit('uid-a11y');
        await tester.pumpAndSettle();

        // At 320x568 @ 200% text scaling, bottom nav switches to Destinations sheet.
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Journey'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Journey'));
        await tester.pumpAndSettle();
        expect(find.text('Photo Gallery'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
  );
}

final class _FakeCreditsRepository implements CreditsRepository {
  _FakeCreditsRepository({
    required int initialCredits,
    this.purchasePending = false,
  }) : _credits = initialCredits;

  int _credits;
  bool purchasePending;
  int reserveCount = 0;
  int commitCount = 0;
  int refundCount = 0;
  final Map<String, int> _activeReservations = {};

  @override
  Future<CreditsBalance> fetchBalance(String uid) async =>
      CreditsBalance(credits: _credits, remoteVerified: true);

  @override
  Future<CreditReservationResult> reserveForVideo({
    required String uid,
    required String requestId,
    int amount = kTransformationVideoCostCredits,
  }) async {
    reserveCount++;
    if (_credits < amount) {
      return CreditReservationResult(
        outcome: CreditReservationOutcome.insufficientCredits,
        remainingCredits: _credits,
      );
    }
    _credits -= amount;
    final id = 'res-$requestId';
    _activeReservations[id] = amount;
    return CreditReservationResult(
      outcome: CreditReservationOutcome.reserved,
      reservationId: id,
      remainingCredits: _credits,
    );
  }

  @override
  Future<void> commitReservation({
    required String uid,
    required String reservationId,
  }) async {
    if (_activeReservations.remove(reservationId) != null) {
      commitCount++;
    }
  }

  @override
  Future<void> refundReservation({
    required String uid,
    required String reservationId,
  }) async {
    final amount = _activeReservations.remove(reservationId);
    if (amount != null) {
      _credits += amount;
      refundCount++;
    }
  }

  @override
  Future<CreditPackPurchaseResult> purchaseCreditPack500(String uid) async {
    if (purchasePending) {
      return CreditPackPurchaseResult(
        status: CreditPackPurchaseStatus.pendingStoreDeployment,
        updatedCredits: _credits,
      );
    }
    _credits += kCreditPackCredits;
    return CreditPackPurchaseResult(
      status: CreditPackPurchaseStatus.purchased,
      updatedCredits: _credits,
    );
  }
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

final class _InMemoryPhase6VaultGateway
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
    bool archived = false,
  }) {
    final now = DateTime.utc(2026, 5, 1).millisecondsSinceEpoch;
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
    photos.add(_photo(id, takenAt));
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
  Future<void> permanentlyDeletePhoto(String id) async {
    photos.removeWhere((p) => p.id == id);
  }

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

final class _FakePhase6StudioRepo
    implements StudioRepository, BackupAndDeletionRepository {
  List<CapturedPhoto> photos = const [];
  final List<SavedStudioProject> savedProjects = [];
  bool failNextRender = false;
  int _projSeq = 0;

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
      startedAt: DateTime.utc(2026, 5, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 5, 1),
      updatedAt: DateTime.utc(2026, 6, 1),
      archived: false,
    );
    return StudioRangeSummary(
      journey: journey,
      photos: photos,
      activeDays: photos.length,
      weights: const [],
      measurements: const [],
      nutritionCount: 0,
      sleepCount: 0,
      activityCount: 0,
      habitCompletedCount: 0,
      profileSettings: const VaultProfileSettings(),
    );
  }

  @override
  Future<List<SavedStudioProject>> listSavedProjects(String journeyId) async =>
      List.unmodifiable(savedProjects);

  @override
  Future<SavedStudioProject> upsertSavedProject({
    String? id,
    required String journeyId,
    required StudioProjectKind kind,
    required String title,
    required String configJson,
    required StudioProjectStatus status,
  }) async {
    final next = SavedStudioProject(
      id: id ?? 'vid-${++_projSeq}',
      journeyId: journeyId,
      kind: kind,
      title: title,
      configJson: configJson,
      status: status,
      createdAt: DateTime.utc(2026, 6, 15),
      updatedAt: DateTime.utc(2026, 6, 15),
    );
    savedProjects.removeWhere((p) => p.id == next.id);
    savedProjects.add(next);
    return next;
  }

  @override
  Future<void> deleteSavedProject(String id) async {
    savedProjects.removeWhere((p) => p.id == id);
  }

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
  }) async {
    if (failNextRender) {
      throw StateError('Simulated local encoder failure');
    }
    return GeneratedExportArtifact(
      ticket: 'transformation_video.mp4',
      byteCount: 4096,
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
    byteCount: 2048,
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
    byteCount: 2048,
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
