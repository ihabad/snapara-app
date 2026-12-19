import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/journeys/data/journey_repository.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/journeys/presentation/journey_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/progress/domain/unit_converter.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UnitConverter & wellbeing rules', () {
    test('enforces 20-400 kg and 1-300 cm bounds cleanly', () {
      expect(UnitConverter.parseWeightInputToGrams('19.9', WeightUnit.kg), isNull);
      expect(UnitConverter.parseWeightInputToGrams('400.1', WeightUnit.kg), isNull);
      expect(UnitConverter.parseWeightInputToGrams('72.5', WeightUnit.kg), 72500);

      final lbGrams = UnitConverter.parseWeightInputToGrams('160.0', WeightUnit.lb);
      expect(lbGrams, isNotNull);
      expect(UnitConverter.gramsToLb(lbGrams!), closeTo(160.0, 0.05));

      expect(UnitConverter.parseLengthInputToMm('0.5', LengthUnit.cm), isNull);
      expect(UnitConverter.parseLengthInputToMm('300.1', LengthUnit.cm), isNull);
      expect(UnitConverter.parseLengthInputToMm('82.4', LengthUnit.cm), 824);
      final inchMm = UnitConverter.parseLengthInputToMm('32.0', LengthUnit.inch);
      expect(inchMm, closeTo(813, 1));
    });

    test('computes neutral summary, 7-day moving average, and >5kg delta warning', () {
      final base = DateTime(2026, 6, 1, 9);
      final records = [
        WeightRecord(
          id: 'w1',
          journeyId: 'j1',
          recordedAt: base,
          weightGrams: 80000,
        ),
        WeightRecord(
          id: 'w2',
          journeyId: 'j1',
          recordedAt: base.add(const Duration(days: 3)),
          weightGrams: 79000,
        ),
        WeightRecord(
          id: 'w3',
          journeyId: 'j1',
          recordedAt: base.add(const Duration(days: 10)),
          weightGrams: 78000,
        ),
      ];
      final summary = UnitConverter.summarizeWeightHistory(records)!;
      expect(summary.startGrams, 80000);
      expect(summary.latestGrams, 78000);
      expect(summary.deltaGrams, -2000);
      expect(summary.percentChange, closeTo(-2.5, 0.001));
      expect(summary.movingAverageGrams, [80000.0, 79500.0, 78500.0]);

      expect(
        UnitConverter.exceedsGentleDailyDelta(
          records,
          base.add(const Duration(days: 10, hours: 12)),
          82500,
        ),
        isFalse,
      );
      expect(
        UnitConverter.exceedsGentleDailyDelta(
          records,
          base.add(const Duration(days: 10, hours: 12)),
          83500,
        ),
        isTrue,
      );
    });
  });

  group('AndroidPreferencesRepository Slice 3B extensions', () {
    const channel = MethodChannel('app.snapara/preferences');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('persists weightUnit, lengthUnit, and hideWeightTracking', () async {
      final store = <String, Object?>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'load':
                return Map<String, Object?>.from(store);
              case 'saveWeightUnit':
                store['weightUnit'] =
                    (call.arguments as Map<Object?, Object?>)['unit'];
                return null;
              case 'saveLengthUnit':
                store['lengthUnit'] =
                    (call.arguments as Map<Object?, Object?>)['unit'];
                return null;
              case 'saveHideWeightTracking':
                store['hideWeightTracking'] =
                    (call.arguments as Map<Object?, Object?>)['hidden'];
                return null;
              default:
                return null;
            }
          });

      final repo = AndroidPreferencesRepository(channel: channel);
      await repo.saveWeightUnit(WeightUnit.lb);
      await repo.saveLengthUnit(LengthUnit.inch);
      await repo.saveHideWeightTracking(true);

      final loaded = await repo.load();
      expect(loaded.weightUnit, WeightUnit.lb);
      expect(loaded.lengthUnit, LengthUnit.inch);
      expect(loaded.hideWeightTracking, isTrue);
    });
  });

  group('JourneyController Free vs Pro entitlement', () {
    test('enforces 1 active journey on Free tier and unlimited on Pro', () async {
      final gateway = _InMemoryCatalogVaultGateway();
      await gateway.open((
        environment: StorageEnvironment.production,
        account: 'uid-journey-entitlement',
      ));
      final controller = JourneyController(VaultJourneyRepository(gateway));
      addTearDown(controller.dispose);

      final first = await controller.createJourney(
        title: 'Chapter 1',
        goalType: JourneyGoalType.fitness,
        startedAt: DateTime(2026, 6, 1),
        durationDays: 90,
        isPro: false,
      );
      expect(first, isNotNull);

      final blockedSecond = await controller.createJourney(
        title: 'Chapter 2',
        goalType: JourneyGoalType.wellness,
        startedAt: DateTime(2026, 6, 2),
        durationDays: 30,
        isPro: false,
      );
      expect(blockedSecond, isNull);
      expect(controller.error, StorageFailure.limit);

      // Archive Chapter 1 -> Free tier now allows creating a fresh chapter.
      expect(
        await controller.setArchived(
          id: first!.id,
          archived: true,
          isPro: false,
        ),
        isTrue,
      );
      final nextChapter = await controller.createJourney(
        title: 'Chapter 2',
        goalType: JourneyGoalType.wellness,
        startedAt: DateTime(2026, 6, 2),
        durationDays: 30,
        isPro: false,
      );
      expect(nextChapter, isNotNull);

      // Pro allows unlimited concurrent active journeys.
      final proChapter = await controller.createJourney(
        title: 'Pro Chapter',
        goalType: JourneyGoalType.recovery,
        startedAt: DateTime(2026, 6, 3),
        durationDays: null,
        isPro: true,
      );
      expect(proChapter, isNotNull);
      expect(controller.activeJourneys.length, 2);

      controller.clear();
      expect(controller.allJourneys, isEmpty);
    });
  });

  testWidgets(
    'Today, Lifestyle, Progress & Profile end-to-end vault flow, unit toggle, hide weight, and 200% text scaling',
    (tester) async {
      final auth = _FakeAuthRepo();
      final gateway = _InMemoryCatalogVaultGateway();
      final prefs = LocalMemoryPreferencesRepository();
      await prefs.saveLockVaultOnAppOpen(true);
      addTearDown(auth.close);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _ActiveAccountBoundaryRepository(),
          preferences: prefs,
          vaultGateway: gateway,
        ),
      );

      auth.emitAccount('uid-slice-3b-user');
      await tester.pumpAndSettle();

      // Open Journey tab for Journey Setup & Timeline.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();

      // 1. Today empty onboarding -> inline Journey Setup card.
      expect(find.text('Journey Setup'), findsOneWidget);
      expect(find.text('Create Journey'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Summer Reset');
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();

      expect(find.text('Summer Reset'), findsWidgets);
      expect(find.text('Day 1 of 90'), findsOneWidget);
      expect(find.textContaining('Strength'), findsOneWidget);

      // 2. Quick Log Nutrition -> unified Timeline updates cleanly on Today.
      await tester.ensureVisible(find.text('Quick Log').first);
      await tester.tap(find.text('Quick Log').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nutrition'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Berry oats');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Berry oats'), findsOneWidget);

      // 3. Navigate to Lifestyle -> log Sleep & Habit.
      await tester.ensureVisible(find.text('Lifestyle'));
      await tester.tap(find.text('Lifestyle'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Quick Log').at(1));
      await tester.tap(find.text('Quick Log').at(1)); // Sleep quick log
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('7 h 30 min'), findsWidgets);

      await tester.ensureVisible(find.text('Add habit'));
      await tester.tap(find.text('Add habit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Hydrate');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Hydrate'), findsOneWidget);

      // 4. Navigate to Mirror -> Progress -> Log weigh-ins, test >5 kg confirmation, switch kg <-> lb, add waist measurement.
      await tester.tap(find.text('Mirror'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(
        find.text('For personal tracking only. Not medical advice.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Log weigh-in'));
      await tester.tap(find.text('Log weigh-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+1.0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('71.0 kg'), findsWidgets);

      // Second weigh-in > 5 kg delta triggers confirmation dialog.
      await tester.ensureVisible(find.text('Log weigh-in'));
      await tester.tap(find.text('Log weigh-in'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.text('+1.0'));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This entry differs by more than 5 kg (10 lb) in a day. Save anyway?',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      expect(find.text('77.0 kg'), findsWidgets);

      // Unit badge toggle switches display without changing stored grams.
      await tester.ensureVisible(find.text('kg'));
      await tester.tap(find.text('kg'));
      await tester.pumpAndSettle();
      expect(find.textContaining('lb'), findsWidgets);

      // Add measurement.
      await tester.ensureVisible(find.text('Add measurement'));
      await tester.tap(find.text('Add measurement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '80.5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Waist: 80.5 cm'), findsOneWidget);

      // 5. Settings (from Home) -> toggle Hide weight tracking ON -> Weight section disappears on Mirror.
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
      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Weight tracking is hidden. You can re-enable it anytime in Profile settings.',
        ),
        findsOneWidget,
      );
      expect(find.text('Log weigh-in'), findsNothing);

      // 6. Accessibility at 320x568 with 200% text scale.
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2.0;
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Backgrounding app revokes lease and clears active domain view.
      gateway.nextAuthResult = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(gateway.opened, isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Biometric Unlock'), findsOneWidget);
      expect(find.text('Summer Reset'), findsNothing);
    },
  );
}

final class _InMemoryCatalogVaultGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  bool nextAuthResult = true;
  int bootSession = 7;
  Duration elapsed = const Duration(hours: 2);
  DateTime wallTime = DateTime.utc(2026, 6, 1, 12);
  StorageIdentity? opened;
  final Map<String, OfflineClockSample> grants = {};

  int _seq = 0;
  final List<Map<String, Object?>> _journeys = [];
  final List<Map<String, Object?>> _timeline = [];
  final List<Map<String, Object?>> _nutrition = [];
  final List<Map<String, Object?>> _sleep = [];
  final List<Map<String, Object?>> _activities = [];
  final List<Map<String, Object?>> _habits = [];
  final Map<(String, int), int> _habitLogs = {};
  final List<Map<String, Object?>> _weights = [];
  final List<Map<String, Object?>> _measurements = [];

  String _nextId() => (++_seq).toString().padLeft(32, '0');

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (bootSession: bootSession, elapsed: elapsed, wallTime: wallTime),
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
  Future<void> open(StorageIdentity identity) async {
    opened = identity;
  }

  @override
  Future<void> close() async {
    opened = null;
  }

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: _journeys.where((j) => j['archived'] != true).length,
    photoCount: 0,
    timelineEntryCount: _timeline.length,
  );

  void _syncTimeline({
    required String journeyId,
    required String eventType,
    required int occurredAt,
    required String referenceId,
    required String summary,
  }) {
    _timeline.removeWhere(
      (e) =>
          e['journeyId'] == journeyId &&
          e['eventType'] == eventType &&
          e['referenceId'] == referenceId,
    );
    _timeline.add({
      'id': _nextId(),
      'journeyId': journeyId,
      'eventType': eventType,
      'occurredAt': occurredAt,
      'mediaId': null,
      'referenceId': referenceId,
      'summary': summary,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    if (opened == null) throw const StorageException(StorageFailure.locked);
    switch (method) {
      case 'listJourneys':
        final includeArchived = arguments['includeArchived'] != false;
        return _journeys
                .where((j) => includeArchived || j['archived'] != true)
                .toList()
            as T;
      case 'createJourney':
        final enforceSingle = arguments['enforceSingleActive'] != false;
        if (enforceSingle &&
            _journeys.any((j) => j['archived'] != true)) {
          throw const StorageException(StorageFailure.limit);
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        final id = _nextId();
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
        _journeys.add(item);
        _syncTimeline(
          journeyId: id,
          eventType: 'journey_started',
          occurredAt: (arguments['startedAt']! as num).toInt(),
          referenceId: id,
          summary: arguments['title']! as String,
        );
        return item as T;
      case 'updateJourney':
        final id = arguments['id']! as String;
        final idx = _journeys.indexWhere((j) => j['id'] == id);
        if (idx < 0) throw const StorageException(StorageFailure.missing);
        _journeys[idx] = {
          ..._journeys[idx],
          'title': arguments['title'],
          'goalType': arguments['goalType'],
          'durationDays': arguments['durationDays'],
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        return _journeys[idx] as T;
      case 'setJourneyArchived':
        final id = arguments['id']! as String;
        final archived = arguments['archived']! as bool;
        final enforceSingle = arguments['enforceSingleActive'] != false;
        final idx = _journeys.indexWhere((j) => j['id'] == id);
        if (idx < 0) throw const StorageException(StorageFailure.missing);
        if (!archived &&
            _journeys[idx]['archived'] == true &&
            enforceSingle &&
            _journeys.any((j) => j['archived'] != true)) {
          throw const StorageException(StorageFailure.limit);
        }
        _journeys[idx] = {
          ..._journeys[idx],
          'archived': archived,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        };
        return _journeys[idx] as T;
      case 'loadTodaySummary':
        final journeyId = arguments['journeyId'] as String?;
        final journey = journeyId != null
            ? _journeys.where((j) => j['id'] == journeyId).firstOrNull
            : _journeys.where((j) => j['archived'] != true).firstOrNull;
        if (journey == null) {
          return {
                'journey': null,
                'events': <Map<String, Object?>>[],
                'photoCount': 0,
                'activeDays': 0,
              }
              as T;
        }
        final jId = journey['id']! as String;
        final start = (arguments['dayStartMs']! as num).toInt();
        final end = (arguments['dayEndMs']! as num).toInt();
        final events = _timeline
            .where(
              (e) =>
                  e['journeyId'] == jId &&
                  (e['occurredAt']! as int) >= start &&
                  (e['occurredAt']! as int) < end,
            )
            .toList()
            .reversed
            .toList();
        return {
              'journey': journey,
              'events': events,
              'photoCount': 0,
              'activeDays': events.isEmpty ? 0 : 1,
            }
            as T;
      case 'listLifestyleDay':
        final jId = arguments['journeyId']! as String;
        final start = (arguments['dayStartMs']! as num).toInt();
        final end = (arguments['dayEndMs']! as num).toInt();
        return {
              'nutrition': _nutrition
                  .where(
                    (n) =>
                        n['journeyId'] == jId &&
                        (n['loggedAt']! as int) >= start &&
                        (n['loggedAt']! as int) < end,
                  )
                  .toList(),
              'sleep': _sleep
                  .where(
                    (n) =>
                        n['journeyId'] == jId &&
                        (n['sleepDate']! as int) >= start &&
                        (n['sleepDate']! as int) < end,
                  )
                  .toList(),
              'activities': _activities
                  .where(
                    (n) =>
                        n['journeyId'] == jId &&
                        (n['loggedAt']! as int) >= start &&
                        (n['loggedAt']! as int) < end,
                  )
                  .toList(),
              'habits': [
                for (final h in _habits.where((h) => h['journeyId'] == jId))
                  {
                    ...h,
                    'completedToday': _habitLogs[(h['id']! as String, start)] ?? 0,
                  },
              ],
            }
            as T;
      case 'listSleepRange':
        return _sleep as T;
      case 'upsertNutrition':
        final id = (arguments['id'] as String?) ?? _nextId();
        _nutrition.removeWhere((n) => n['id'] == id);
        _nutrition.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'loggedAt': arguments['loggedAt'],
          'mealSlot': arguments['mealSlot'],
          'calories': arguments['calories'],
          'proteinTenthsG': arguments['proteinTenthsG'],
          'note': arguments['note'],
        });
        _syncTimeline(
          journeyId: arguments['journeyId']! as String,
          eventType: 'nutrition',
          occurredAt: (arguments['loggedAt']! as num).toInt(),
          referenceId: id,
          summary:
              (arguments['note'] as String?) ?? (arguments['mealSlot']! as String),
        );
        return id as T;
      case 'upsertSleep':
        final id = (arguments['id'] as String?) ?? _nextId();
        _sleep.removeWhere((s) => s['id'] == id);
        _sleep.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'sleepDate': arguments['sleepDate'],
          'durationMinutes': arguments['durationMinutes'],
          'quality': arguments['quality'],
          'note': arguments['note'],
        });
        return id as T;
      case 'upsertActivity':
        final id = (arguments['id'] as String?) ?? _nextId();
        _activities.removeWhere((a) => a['id'] == id);
        _activities.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'loggedAt': arguments['loggedAt'],
          'activityType': arguments['activityType'],
          'durationMinutes': arguments['durationMinutes'],
          'calories': arguments['calories'],
          'note': arguments['note'],
        });
        return id as T;
      case 'createHabit':
        final id = _nextId();
        _habits.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'title': arguments['title'],
          'targetPerDay': arguments['targetPerDay'],
          'archived': false,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
        });
        return id as T;
      case 'upsertHabitLog':
        _habitLogs[(
          arguments['habitId']! as String,
          (arguments['loggedDate']! as num).toInt(),
        )] = (arguments['completedCount']! as num).toInt();
        return null;
      case 'listWeightRecords':
        final jId = arguments['journeyId']! as String;
        return _weights.where((w) => w['journeyId'] == jId).toList() as T;
      case 'upsertWeightRecord':
        final id = (arguments['id'] as String?) ?? _nextId();
        _weights.removeWhere((w) => w['id'] == id);
        _weights.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'recordedAt': arguments['recordedAt'],
          'weightGrams': arguments['weightGrams'],
          'note': arguments['note'],
        });
        _weights.sort(
          (a, b) => (a['recordedAt']! as int).compareTo(b['recordedAt']! as int),
        );
        return id as T;
      case 'deleteWeightRecord':
        _weights.removeWhere((w) => w['id'] == arguments['id']);
        return null;
      case 'listMeasurementRecords':
        final jId = arguments['journeyId']! as String;
        return _measurements.where((m) => m['journeyId'] == jId).toList() as T;
      case 'upsertMeasurementRecord':
        final id = (arguments['id'] as String?) ?? _nextId();
        _measurements.removeWhere((m) => m['id'] == id);
        _measurements.add({
          'id': id,
          'journeyId': arguments['journeyId'],
          'recordedAt': arguments['recordedAt'],
          'metric': arguments['metric'],
          'valueMillimeters': arguments['valueMillimeters'],
          'note': arguments['note'],
        });
        return id as T;
      case 'deleteMeasurementRecord':
        _measurements.removeWhere((m) => m['id'] == arguments['id']);
        return null;
      default:
        return null;
    }
  }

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
  Future<void> signOut() async {
    emitAccount(null);
  }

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
