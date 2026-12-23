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
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/timeline/presentation/today_tab_view.dart';
import 'package:snapara_app/features/workspace/presentation/localized_domain_labels.dart';

void main() {
  testWidgets(
    'Journey Setup custom duration validation, Today Switcher, Quick Log hide-weight, 7-day strip, and vault photo timeline work end-to-end',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _JourneyTodayFakeGateway();
      final prefs = LocalMemoryPreferencesRepository();
      final captureRepo = _FakeCaptureRepository();
      final boundary = _MutableAccountBoundaryRepository(plan: PlanTier.free);
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: boundary,
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: captureRepo,
        ),
      );
      auth.emit('uid-today-ui');
      await tester.pumpAndSettle();

      // Open Journey tab (Timeline & Journey Setup).
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();

      // Onboarding validation: empty title + out-of-range custom days.
      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), '4000');
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a value to continue.'), findsOneWidget);
      expect(find.text('Enter between 1 and 3650 days.'), findsOneWidget);

      // Select Endurance + 45 custom days -> Start Journey.
      await tester.ensureVisible(find.text('Endurance'));
      await tester.tap(find.text('Endurance'));
      await tester.enterText(
        find.byType(TextFormField).first,
        '90-Day Fitness Reset',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '45');
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();

      expect(find.text('90-Day Fitness Reset'), findsWidgets);
      expect(find.text('Day 1 of 45'), findsOneWidget);
      expect(find.textContaining('Endurance'), findsOneWidget);
      expect(find.text('Switch'), findsOneWidget);

      // Verify Switch manager enforces Free tier 1-active-journey limit.
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Snapara Free includes 1 active journey'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Verify Quick Log shows Weight tracking by default, then respects Hide weight tracking.
      await tester.ensureVisible(find.text('Quick Log'));
      await tester.tap(find.text('Quick Log'));
      await tester.pumpAndSettle();
      expect(find.text('Log weigh-in'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Measurement Units'));
      await tester.tap(find.text('Measurement Units'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hide weight tracking'));
      await tester.tap(find.text('Hide weight tracking'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Quick Log'));
      await tester.tap(find.text('Quick Log'));
      await tester.pumpAndSettle();
      expect(find.text('Log weigh-in'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Add a photo capture to Today's vault timeline and reload -> thumbnail renders cleanly.
      final activeId = gateway.journeys.first['id']! as String;
      gateway.seedPhotoEvent(journeyId: activeId, mediaId: 'media-today-1');
      captureRepo.seedPhoto(
        CapturedPhoto(
          id: 'media-today-1',
          sha256: 'hash-today-1',
          byteCount: 68,
          takenAt: DateTime.now(),
          pose: CapturePose.front,
          orientation: 0,
          journey: activeId,
        ),
      );
      // Select another day then back to today to reload Today summary.
      final yesterday = DateTime.now()
          .subtract(const Duration(days: 1))
          .day
          .toString();
      final yesterdayFinder = find.descendant(
        of: find.byType(SelectableWeekStrip),
        matching: find.text(yesterday),
      );
      await tester.ensureVisible(yesterdayFinder);
      await tester.tap(yesterdayFinder);
      await tester.pumpAndSettle();
      expect(find.text('No entries logged for this day yet.'), findsOneWidget);

      final todayDay = DateTime.now().day.toString();
      final todayFinder = find.descendant(
        of: find.byType(SelectableWeekStrip),
        matching: find.text(todayDay),
      );
      await tester.ensureVisible(todayFinder);
      await tester.tap(todayFinder);
      await tester.pumpAndSettle();
      expect(find.text('Morning Check-In Photo'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Journey Setup and Today Dashboard hold >=48dp targets with zero overflow at 320x568 @ 200% scale in Dark & Light themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final themeMode in [ThemeMode.dark, ThemeMode.light]) {
        final auth = _FakeAuthRepo();
        final gateway = _JourneyTodayFakeGateway();
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveThemeMode(themeMode);
        addTearDown(auth.close);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpWidget(
          MyApp(
            key: ValueKey('scaled-today-$themeMode'),
            authentication: auth,
            accountBoundary: _MutableAccountBoundaryRepository(plan: PlanTier.pro),
            preferences: prefs,
            vaultGateway: gateway,
          ),
        );
        auth.emit('uid-scaled-$themeMode');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Home').first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Journey').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Journey').last);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'Pro Chapter');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final startBtn = find.text('Start Journey');
        await tester.ensureVisible(startBtn);
        expect(
          tester
              .getSize(
                find.ancestor(of: startBtn, matching: find.byType(InkWell)).first,
              )
              .height,
          greaterThanOrEqualTo(48),
        );
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        // Check >=48dp Switch, Capture, and Quick Log controls inside TodayTabView.
        for (final label in ['Switch', 'Capture', 'Quick Log']) {
          final target = find.descendant(
            of: find.byType(TodayTabView),
            matching: find.text(label),
          ).first;
          await tester.ensureVisible(target);
          final size = tester.getSize(
            find.ancestor(of: target, matching: find.byType(InkWell)).first,
          );
          expect(size.height, greaterThanOrEqualTo(48));
        }

        // Verify 200% text scaling on 320x568 stays overflow-free.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MyApp(
              key: ValueKey('scaled-200-$themeMode'),
              authentication: auth,
              accountBoundary: _MutableAccountBoundaryRepository(plan: PlanTier.pro),
              preferences: prefs,
              vaultGateway: gateway,
            ),
          ),
        );
        auth.emit('uid-scaled-$themeMode');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Home').first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Journey').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Journey').last);
        await tester.pumpAndSettle();
        expect(find.text('Pro Chapter'), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('all 6 supported locales render Journey Setup cleanly', (
    tester,
  ) async {
    final expectedHeaders = <Locale, String>{
      const Locale('en'): 'Journey Setup',
      const Locale('es'): 'Configuración del proceso',
      const Locale('th'): 'ตั้งค่าเส้นทาง',
      const Locale('id'): 'Pengaturan Perjalanan',
      const Locale('vi'): 'Thiết Lập Hành Trình',
      const Locale('pt', 'BR'): 'Configurar jornada',
    };

    for (final entry in expectedHeaders.entries) {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [entry.key];
      addTearDown(dispatcher.clearLocalesTestValue);

      final auth = _FakeAuthRepo();
      final gateway = _JourneyTodayFakeGateway();
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          key: ValueKey('loc-${entry.key.toLanguageTag()}'),
          authentication: auth,
          accountBoundary: _MutableAccountBoundaryRepository(plan: PlanTier.free),
          preferences: LocalMemoryPreferencesRepository(),
          vaultGateway: gateway,
        ),
      );
      auth.emit('uid-loc-${entry.key.languageCode}');
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.route_outlined));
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

final class _MutableAccountBoundaryRepository
    implements AccountBoundaryRepository {
  _MutableAccountBoundaryRepository({required this.plan});
  final PlanTier plan;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async => AccountSummary(
    uid: uid,
    status: AccountStatus.active,
    plan: plan,
    remoteVerified: true,
  );
}

final class _FakeCaptureRepository implements ProductionCaptureRepository {
  final List<CapturedPhoto> _photos = [];
  static final Uint8List _oneByOnePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  void seedPhoto(CapturedPhoto photo) => _photos.add(photo);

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

final class _JourneyTodayFakeGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};
  int _seq = 0;
  final List<Map<String, Object?>> journeys = [];
  final List<Map<String, Object?>> _events = [];

  void seedPhotoEvent({required String journeyId, required String mediaId}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _events.add({
      'id': 'ev-${++_seq}',
      'journeyId': journeyId,
      'eventType': 'photo',
      'occurredAt': now,
      'createdAt': now,
      'mediaId': mediaId,
      'referenceId': mediaId,
      'summary': 'Morning Check-In Photo',
    });
  }

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 7,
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
  Future<void> open(StorageIdentity identity) async {
    opened = identity;
  }

  @override
  Future<void> close() async {
    opened = null;
  }

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: journeys.where((j) => j['archived'] != true).length,
    photoCount: 0,
    timelineEntryCount: _events.length,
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
          'journeyCount': journeys.length,
          'photoCount': 0,
          'timelineEntryCount': _events.length,
        } as T;
      case 'listJourneys':
        final includeArchived = arguments['includeArchived'] != false;
        return journeys
                .where((j) => includeArchived || j['archived'] != true)
                .toList()
            as T;
      case 'createJourney':
        final enforceSingle = arguments['enforceSingleActive'] != false;
        if (enforceSingle && journeys.any((j) => j['archived'] != true)) {
          throw const StorageException(StorageFailure.limit);
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        final id = 'j-${++_seq}';
        final item = <String, Object?>{
          'id': id,
          'title': arguments['title'],
          'goalType': arguments['goalType'],
          'startedAt': arguments['startedAt'],
          'durationDays': arguments['durationDays'],
          'createdAt': now,
          'updatedAt': now,
          'archived': false,
        };
        journeys.add(item);
        _events.add({
          'id': 'ev-${++_seq}',
          'journeyId': id,
          'eventType': 'journey_started',
          'occurredAt': arguments['startedAt'],
          'createdAt': now,
          'referenceId': id,
          'summary': arguments['title'],
        });
        return item as T;
      case 'updateJourney':
        final id = arguments['id']! as String;
        final idx = journeys.indexWhere((j) => j['id'] == id);
        if (idx < 0) throw const StorageException(StorageFailure.missing);
        journeys[idx] = {
          ...journeys[idx],
          'title': arguments['title'],
          'goalType': arguments['goalType'],
          'durationDays': arguments['durationDays'],
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        return journeys[idx] as T;
      case 'setJourneyArchived':
        final id = arguments['id']! as String;
        final archived = arguments['archived']! as bool;
        final idx = journeys.indexWhere((j) => j['id'] == id);
        if (idx < 0) throw const StorageException(StorageFailure.missing);
        journeys[idx] = {...journeys[idx], 'archived': archived};
        return journeys[idx] as T;
      case 'loadTodaySummary':
        final journeyId = arguments['journeyId'] as String?;
        final startMs = (arguments['dayStartMs']! as num).toInt();
        final endMs = (arguments['dayEndMs']! as num).toInt();
        final journey = journeyId != null
            ? journeys.where((j) => j['id'] == journeyId).firstOrNull
            : journeys.where((j) => j['archived'] != true).firstOrNull;
        final events = journey == null
            ? const <Map<String, Object?>>[]
            : _events
                  .where(
                    (e) =>
                        e['journeyId'] == journey['id'] &&
                        (e['occurredAt']! as num).toInt() >= startMs &&
                        (e['occurredAt']! as num).toInt() < endMs,
                  )
                  .toList();
        return {
          'journey': journey,
          'events': events,
          'photoCount': events.where((e) => e['eventType'] == 'photo').length,
          'activeDays': events.isEmpty ? 0 : 1,
        } as T;
      case 'listLifestyleDay':
        return {
          'nutrition': const [],
          'sleep': const [],
          'activity': const [],
          'habits': const [],
        } as T;
      case 'listWeightRecords':
      case 'listMeasurementRecords':
      case 'listTimelineEvents':
      case 'listSavedStudioProjects':
        return const <Object?>[] as T;
      case 'loadReportOverview':
        return {
          'journeyId': arguments['journeyId'],
          'totalPhotos': 0,
          'posesCovered': 0,
          'activeDays': 0,
          'nutritionEntries': 0,
          'sleepEntries': 0,
          'activityEntries': 0,
          'habitLogs': 0,
          'weightRecords': 0,
          'measurementRecords': 0,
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
