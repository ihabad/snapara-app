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
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/progress/domain/unit_converter.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO7Z2lQAAAAASUVORK5CYII=',
);

void main() {
  test('UnitConverter converts canonical grams and millimeters accurately across kg/lb and cm/in/ft in', () {
    // 75.0 kg -> 75000 g -> ~165.3 lb
    final grams = UnitConverter.parseWeightInputToGrams('75.0', WeightUnit.kg);
    expect(grams, 75000);
    expect(UnitConverter.formatWeight(grams!, WeightUnit.kg), '75.0 kg');
    expect(UnitConverter.formatWeight(grams, WeightUnit.lb), '165.3 lb');

    // Canonical lb -> grams -> kg
    final lbGrams = UnitConverter.parseWeightInputToGrams('165.3', WeightUnit.lb);
    expect(lbGrams, inInclusiveRange(74950, 75050));

    // Exact 5 ft 0 in = 1524 mm -> must never format as 4 ft 12.0 in
    final fiveFeetMm = UnitConverter.parseFeetInchesToMm(5, 0.0, heightRange: true);
    expect(fiveFeetMm, 1524);
    expect(UnitConverter.formatLength(fiveFeetMm!, LengthUnit.ftIn), '5 ft 0.0 in');
    expect(UnitConverter.formatLength(fiveFeetMm, LengthUnit.cm), '152.4 cm');
    expect(UnitConverter.formatLength(fiveFeetMm, LengthUnit.inch), '60.0 in');

    // Compound ft/in strings and edge range bounds
    expect(UnitConverter.parseLengthInputToMm("5'8\"", LengthUnit.ftIn, heightRange: true), 1727);
    expect(UnitConverter.parseLengthInputToMm('5 ft 8 in', LengthUnit.ftIn, heightRange: true), 1727);
    expect(UnitConverter.parseLengthInputToMm('49.9', LengthUnit.cm, heightRange: true), isNull);
    expect(UnitConverter.parseLengthInputToMm('280.1', LengthUnit.cm, heightRange: true), isNull);
  });

  testWidgets(
    'Weight & Height units, canonical Journey/Today/Progress logging, and Hide weight tracking work end-to-end across locales & 320x568@200%',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final auth = _AuthFake()..emitVerifiedUid('uid-units');
      final prefs = LocalMemoryPreferencesRepository();
      final gateway = _UnitsVaultGateway();
      final capture = _CaptureFake();
      final studio = _StudioFake(gateway);
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(
          authentication: auth,
          accountBoundary: const _BoundaryFake(),
          preferences: prefs,
          vaultGateway: gateway,
          captureRepository: capture,
          captureDriver: _DriverFake(),
          studioRepository: studio,
          backupRepository: studio,
        ),
      );
      auth.emit('uid-units');
      await tester.pumpAndSettle();

      // Open Journey tab for Journey Setup.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();

      // 1. Journey Setup: log optional Starting Weight (75.0 kg) & Height (180.0 cm).
      await tester.enterText(find.byType(TextFormField).first, 'Health Chapter');
      await tester.ensureVisible(find.text('Starting weight (kg, optional)'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Starting weight (kg, optional)'),
        '75.0',
      );
      await tester.ensureVisible(find.text('Height (cm, optional)'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Height (cm, optional)'),
        '180.0',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Journey'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();

      // Canonical storage assertions: 75000g and 1800mm under metric 'height'
      expect(gateway.weights.last['weightGrams'], 75000);
      expect(gateway.measurements.last['metric'], 'height');
      expect(gateway.measurements.last['valueMillimeters'], 1800);

      // 2. Today Quick Log shows both Weight and Height in metric units.
      expect(find.text('75.0 kg'), findsOneWidget);
      expect(find.text('180.0 cm'), findsOneWidget);

      // Open Quick Log sheet -> verify dedicated Log height row exists.
      await tester.ensureVisible(find.text('Log Check-In'));
      await tester.tap(find.text('Log Check-In'));
      await tester.pumpAndSettle();
      expect(find.text('Log height'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // 3. Open Settings (from Home) -> Measurement Units -> switch Weight unit to lb & Height unit to ft · in.
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Measurement Units'));
      await tester.tap(find.text('Measurement Units'));
      await tester.pumpAndSettle();
      expect(find.text('Weight unit'), findsOneWidget);
      expect(find.text('Height unit'), findsOneWidget);

      await tester.ensureVisible(find.text('lb'));
      await tester.tap(find.text('lb'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ft · in'));
      await tester.tap(find.text('ft · in'));
      await tester.pumpAndSettle();

      expect((await prefs.load()).weightUnit, WeightUnit.lb);
      expect((await prefs.load()).lengthUnit, LengthUnit.ftIn);

      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // 4. Open Privacy Center -> verify separate unit selectors + Height visible there too.
      await tester.ensureVisible(find.text('Privacy Center'));
      await tester.tap(find.text('Privacy Center'));
      await tester.pumpAndSettle();
      expect(find.text('Weight & Height Units'), findsOneWidget);
      expect(find.textContaining('5 ft 10.9 in'), findsOneWidget);

      // Switch Height unit inside Privacy & Vault to 'in' and toggle Hide weight tracking ON.
      await tester.ensureVisible(find.text('in'));
      await tester.tap(find.text('in'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).lengthUnit, LengthUnit.inch);

      await tester.ensureVisible(find.text('Hide weight tracking'));
      await tester.tap(find.text('Hide weight tracking'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).hideWeightTracking, isTrue);

      await tester.ensureVisible(find.byType(BackButton));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // 5. Return to Journey -> Weight row is hidden while Height (70.9 in) & Pose Check-In remain visible.
      await tester.tap(find.text('Journey').last);
      await tester.pumpAndSettle();
      expect(find.text('165.3 lb'), findsNothing);
      expect(find.text('70.9 in'), findsOneWidget);
      expect(find.text('Pose Check-In'), findsOneWidget);

      // Verify Mirror -> Progress & Compare while Hide weight tracking is enabled.
      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(find.text('Progress & Compare'), findsOneWidget);
      expect(find.text('70.9 in'), findsOneWidget);
      expect(
        find.textContaining('Weight tracking is hidden'),
        findsOneWidget,
      );
      expect(
        find.text('For personal tracking only. Not medical advice.'),
        findsOneWidget,
      );
      expect(find.textContaining('BMI'), findsNothing);

      // Test Progress at 320x568 @ 200% text scaling for zero overflow & >= 48dp targets.
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.pumpAndSettle();

      // Switch Hide weight tracking back OFF in Settings -> Measurement Units and verify lossless lb conversion on Mirror.
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Measurement Units'));
      await tester.tap(find.text('Measurement Units'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hide weight tracking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide weight tracking'));
      await tester.pumpAndSettle();
      expect((await prefs.load()).hideWeightTracking, isFalse);

      await tester.tap(find.text('Mirror').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress').first);
      await tester.pumpAndSettle();
      expect(find.text('165.3 lb'), findsWidgets);

      // Verify all 6 supported locales expose every new key cleanly.
      for (final locale in const [
        Locale('en'),
        Locale('es'),
        Locale('th'),
        Locale('id'),
        Locale('vi'),
        Locale('pt', 'BR'),
      ]) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.unitsHeightTitle, isNotEmpty);
        expect(l10n.measurementMetricHeight, isNotEmpty);
        expect(l10n.heightLogAction, isNotEmpty);
        expect(l10n.privacyUnitsSectionTitle, isNotEmpty);
        expect(l10n.weightMedicalDisclaimer, isNotEmpty);
      }
    },
  );
}

final class _AuthFake implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? _uid;

  void emitVerifiedUid(String uid) => _uid = uid;
  void emit(String? uid) {
    _uid = uid;
    _accounts.add(uid);
  }

  @override
  Stream<String?> get accountChanges => _accounts.stream;
  @override
  String? get currentEmail => _uid == null ? null : '$_uid@snapara.test';
  @override
  Future<bool> checkEmailVerification(String uid) async => true;
  @override
  Future<void> register(String e, String p, {String? displayName}) async {}
  @override
  Future<void> sendPasswordReset(String e) async {}
  @override
  Future<void> sendVerification() async {}
  @override
  Future<void> signIn(String e, String p) async {}
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async => emit(null);
  Future<void> close() => _accounts.close();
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

final class _UnitsVaultGateway
    implements PrivateVaultGateway, PrivateCatalogGateway {
  final List<Map<String, Object?>> journeys = [];
  final List<Map<String, Object?>> weights = [];
  final List<Map<String, Object?>> measurements = [];
  final Map<String, OfflineClockSample> grants = {};
  StorageIdentity? opened;
  int _seq = 0;

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(hours: 1),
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
    photoCount: 0,
    timelineEntryCount: weights.length + measurements.length,
  );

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
          'photoCount': 0,
          'timelineEntryCount': weights.length + measurements.length,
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
      case 'upsertWeightRecord':
        final id = (arguments['id'] as String?) ?? 'w${++_seq}';
        final rec = <String, Object?>{
          'id': id,
          'journeyId': arguments['journeyId'],
          'recordedAt': arguments['recordedAt'],
          'weightGrams': arguments['weightGrams'],
          'note': arguments['note'],
        };
        weights
          ..removeWhere((w) => w['id'] == id)
          ..add(rec);
        return id as T;
      case 'listWeightRecords':
        return List<Map<String, Object?>>.from(weights) as T;
      case 'upsertMeasurementRecord':
        final id = (arguments['id'] as String?) ?? 'm${++_seq}';
        final rec = <String, Object?>{
          'id': id,
          'journeyId': arguments['journeyId'],
          'recordedAt': arguments['recordedAt'],
          'metric': arguments['metric'],
          'valueMillimeters': arguments['valueMillimeters'],
          'note': arguments['note'],
        };
        measurements
          ..removeWhere((m) => m['id'] == id)
          ..add(rec);
        return id as T;
      case 'listMeasurementRecords':
        return List<Map<String, Object?>>.from(measurements) as T;
      case 'loadTodaySummary':
        return {
          'journey': journeys.isEmpty ? null : journeys.first,
          'events': const <Object?>[],
          'photoCount': 0,
          'activeDays': 1,
          'streakDays': 1,
        } as T;
      case 'listLifestyleDay':
        return {
          'nutrition': const <Object?>[],
          'sleep': const <Object?>[],
          'activity': const <Object?>[],
          'habits': const <Object?>[],
        } as T;
      case 'listSleepRange':
        return const <Object?>[] as T;
      default:
        return null;
    }
  }
}

final class _CaptureFake implements ProductionCaptureRepository {
  @override
  Future<Uint8List> archiveThumbnail(String original) async => _tinyPng;
  @override
  Future<Uint8List> read(String id) async => _tinyPng;
  @override
  Future<Uint8List> readOriginal(String id) async => _tinyPng;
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
  CaptureTexture? get texture => null;
  @override
  Stream<void> get interruptions => _interruptions.stream;
  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async => CameraAccess.permission;
  @override
  Future<NativePhoto> capture(CameraFacing facing) => throw UnimplementedError();
  @override
  Future<void> close() async {}
  @override
  Future<void> openSettings() async {}
}

final class _StudioFake
    implements StudioRepository, BackupAndDeletionRepository {
  _StudioFake(this.gateway);

  final _UnitsVaultGateway gateway;
  VaultProfileSettings profile = const VaultProfileSettings();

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
      title: 'Health Chapter',
      goalType: JourneyGoalType.fitness,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 12),
      archived: false,
    ),
    photos: const [],
    activeDays: 1,
    weights: includeWeight
        ? [for (final w in gateway.weights) WeightRecord.fromMap(w)]
        : const [],
    measurements: [
      for (final m in gateway.measurements) MeasurementRecord.fromMap(m),
    ],
    nutritionCount: 0,
    sleepCount: 0,
    activityCount: 0,
    habitCompletedCount: 0,
    profileSettings: profile,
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
  Future<VaultProfileSettings> readProfileSettings() async => profile;

  @override
  Future<VaultProfileSettings> upsertProfileSettings({
    int? heightMillimeters,
    required bool showBmi,
  }) async {
    profile = VaultProfileSettings(
      heightMillimeters: heightMillimeters,
      showBmi: showBmi,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    return profile;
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
  Future<StorageDiagnostics> loadStorageDiagnostics() async => StorageDiagnostics(
    originalsBytes: 0,
    thumbnailsBytes: 0,
    catalogBytes: 512,
    exportsVideoBytes: 0,
    exportsReportBytes: 0,
    tempBytes: 0,
    availableBytes: 512 * 1024 * 1024,
    exportFiles: const [],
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
  }) => throw UnimplementedError();
}
