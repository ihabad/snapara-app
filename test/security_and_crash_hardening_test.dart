import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/presentation/production_capture_controller.dart';
import 'package:snapara_app/features/journeys/data/journey_repository.dart';
import 'package:snapara_app/features/journeys/domain/journey.dart';
import 'package:snapara_app/features/journeys/presentation/journey_controller.dart';
import 'package:snapara_app/features/lifestyle/data/lifestyle_repository.dart';
import 'package:snapara_app/features/lifestyle/domain/lifestyle_entry.dart';
import 'package:snapara_app/features/lifestyle/presentation/lifestyle_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/progress/data/progress_repository.dart';
import 'package:snapara_app/features/progress/domain/progress_records.dart';
import 'package:snapara_app/features/progress/presentation/progress_controller.dart';
import 'package:snapara_app/features/reports/data/vault_studio_repository.dart';
import 'package:snapara_app/features/reports/domain/studio_models.dart';
import 'package:snapara_app/features/reports/presentation/reports_controller.dart';
import 'package:snapara_app/features/reports/presentation/vault_backup_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthenticationController preemption & fail-closed guards', () {
    test(
      'signOut preempts stalled signIn and clears working state cleanly',
      () async {
        final authRepo = _StalledAuthRepository();
        final controller = AuthenticationController(authRepo);
        addTearDown(controller.dispose);
        authRepo.emitUid('user-1');
        await Future<void>.delayed(Duration.zero);
        expect(controller.stage, AuthenticationStage.verified);

        final signInFuture = controller.signIn(
          'alex@example.com',
          'correct-horse-battery',
        );
        expect(controller.working, isTrue);

        await controller.signOut();
        expect(controller.working, isFalse);
        expect(controller.stage, AuthenticationStage.signedOut);

        authRepo.signInCompleter.completeError(
          const AuthFailure(AuthFailureReason.invalidCredentials),
        );
        await signInFuture;
        expect(controller.working, isFalse);
        expect(controller.failureReason, isNull);
        expect(controller.notice, AuthenticationNotice.none);
      },
    );

    test('signOut failure still moves stage to unavailable fail-closed', () async {
      final authRepo = _StalledAuthRepository()..signOutShouldThrow = true;
      final controller = AuthenticationController(authRepo);
      addTearDown(controller.dispose);
      authRepo.emitUid('user-1');
      await Future<void>.delayed(Duration.zero);

      await controller.signOut();
      expect(controller.working, isFalse);
      expect(controller.stage, AuthenticationStage.unavailable);
      expect(controller.uid, isNull);
    });
  });

  group('VaultBackupController validation, single-flight & diagnostics', () {
    test('rejects short or overlong backup passwords before opening picker', () async {
      final repo = _FakeBackupRepository();
      final controller = VaultBackupController(repo);
      addTearDown(controller.dispose);

      final tooShort = await controller.createEncryptedBackup(
        password: 'short',
        enableRecoveryKey: false,
        suggestedFileName: 'test.snaparabak',
      );
      expect(tooShort, isNull);
      expect(controller.error, StorageFailure.invalidMedia);
      expect(repo.pickSaveCalls, 0);

      final tooLong = await controller.createEncryptedBackup(
        password: 'x' * 257,
        enableRecoveryKey: false,
        suggestedFileName: 'test.snaparabak',
      );
      expect(tooLong, isNull);
      expect(controller.error, StorageFailure.invalidMedia);
      expect(repo.pickSaveCalls, 0);
    });

    test(
      'single-flight prevents duplicate backup & ignores post-backup diagnostics failure',
      () async {
        final repo = _FakeBackupRepository()
          ..diagnosticsShouldFail = true
          ..backupGate = Completer<void>();
        final controller = VaultBackupController(repo);
        addTearDown(controller.dispose);

        final first = controller.createEncryptedBackup(
          password: 'strong-passphrase-1',
          enableRecoveryKey: true,
          suggestedFileName: 'snapara.snaparabak',
        );
        final second = controller.createEncryptedBackup(
          password: 'strong-passphrase-2',
          enableRecoveryKey: true,
          suggestedFileName: 'snapara-dup.snaparabak',
        );

        expect(controller.busy, isTrue);
        repo.backupGate!.complete();

        final r1 = await first;
        final r2 = await second;
        expect(r1, isNotNull);
        expect(r2, isNull);
        expect(repo.createBackupCalls, 1);
        expect(controller.busy, isFalse);
        expect(controller.error, isNull);
      },
    );
  });

  group('ReportsController single-flight, JSON safety & error handling', () {
    test(
      'drops concurrent exports, encodes quotes safely in configJson, and traps share/delete errors',
      () async {
        final repo = _FakeStudioRepository();
        final controller = ReportsController(
          repo,
          clock: () => DateTime.utc(2026, 6, 15),
        );
        addTearDown(controller.dispose);

        await controller.load(journeyId: 'j1', includeWeight: false);
        repo.pdfGate = Completer<void>();

        final first = controller.exportPdfReport(
          isPro: true,
          title: 'Report "Q2"',
          rangeLabel: 'June "2026" \\ Sprint',
          statsSummary: '4 photos',
          disclaimer: 'For personal tracking only. Not medical advice.',
          beforeCaption: 'Day 1',
          afterCaption: 'Day 30',
          detailLines: const ['Line 1'],
        );
        final second = controller.exportPdfReport(
          isPro: true,
          title: 'Duplicate',
          rangeLabel: 'Duplicate',
          statsSummary: '',
          disclaimer: '',
          beforeCaption: '',
          afterCaption: '',
          detailLines: const [],
        );

        expect(controller.exporting, isTrue);
        repo.pdfGate!.complete();
        expect(await first, isNotNull);
        expect(await second, isNull);
        expect(repo.savedProjects.length, 1);
        final decoded =
            jsonDecode(repo.savedProjects.single.configJson)
                as Map<String, Object?>;
        expect(decoded['range'], 'June "2026" \\ Sprint');

        await controller.cancelRender();
        await controller.shareArtifact(
          const GeneratedExportArtifact(
            ticket: 'exp-1',
            byteCount: 128,
            mimeType: 'application/pdf',
          ),
        );
        expect(controller.error, StorageFailure.unavailable);

        await controller.deleteSavedProject('missing');
        expect(controller.error, StorageFailure.unavailable);
      },
    );
  });

  group('Domain controller single-flight, catch-all & cache bounds', () {
    test('JourneyController rejects overlapping mutations cleanly', () async {
      final repo = _FakeJourneyRepository()..createGate = Completer<void>();
      final controller = JourneyController(repo);
      addTearDown(controller.dispose);

      final first = controller.createJourney(
        title: 'First',
        goalType: JourneyGoalType.strength,
        startedAt: DateTime.utc(2026, 1, 1),
        durationDays: 90,
        isPro: false,
      );
      final second = controller.createJourney(
        title: 'Second',
        goalType: JourneyGoalType.wellness,
        startedAt: DateTime.utc(2026, 1, 1),
        durationDays: 30,
        isPro: false,
      );

      repo.createGate!.complete();
      expect(await first, isNotNull);
      expect(await second, isNull);
      expect(repo.createCount, 1);
    });

    test('LifestyleController and ProgressController trap non-Storage exceptions', () async {
      final lifestyleRepo = _FakeLifestyleRepository();
      final lifestyle = LifestyleController(lifestyleRepo);
      addTearDown(lifestyle.dispose);
      await lifestyle.load(journeyId: 'j1');
      final lifestyleOk = await lifestyle.saveNutrition(
        journeyId: 'j1',
        loggedAt: DateTime.utc(2026, 6, 1),
        mealSlot: MealSlot.lunch,
        calories: 500,
      );
      expect(lifestyleOk, isFalse);
      expect(lifestyle.error, StorageFailure.unavailable);

      final progressRepo = _FakeProgressRepository();
      final progress = ProgressController(progressRepo);
      addTearDown(progress.dispose);
      await progress.load(journeyId: 'j1');
      final progressOk = await progress.saveWeight(
        journeyId: 'j1',
        recordedAt: DateTime.utc(2026, 6, 1),
        weightGrams: 70000,
      );
      expect(progressOk, isFalse);
      expect(progress.error, StorageFailure.unavailable);
    });

    test(
      'ProductionCaptureController bounds thumbnail cache to maxCachedThumbnails',
      () async {
        final captureRepo = _FakeProductionCaptureRepository();
        final controller = ProductionCaptureController(captureRepo);
        addTearDown(controller.dispose);

        for (var i = 0; i < ProductionCaptureController.maxCachedThumbnails + 10; i++) {
          final bytes = await controller.ensureThumbnail('photo-$i');
          expect(bytes, isNotNull);
        }

        expect(controller.cachedThumbnail('photo-0'), isNull);
        expect(controller.cachedThumbnail('photo-9'), isNull);
        expect(controller.cachedThumbnail('photo-10'), isNotNull);
        expect(
          controller.cachedThumbnail(
            'photo-${ProductionCaptureController.maxCachedThumbnails + 9}',
          ),
          isNotNull,
        );
      },
    );
  });

  group('Native bridge parsing & exception resilience', () {
    test('rejects corrupt native maps with StorageException.unavailable', () {
      expect(
        () => VaultCaptureRepository.parseCapturedPhoto({
          'id': 'p1',
          'sha256': 'abc',
          'byteCount': 120,
          'takenAt': 1000,
          'pose': 'invalid_pose',
        }),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.unavailable,
          ),
        ),
      );
      expect(
        () => VaultCaptureRepository.parseCapturedPhoto({'id': 'p1'}),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.unavailable,
          ),
        ),
      );
      expect(
        () => ProductionCameraDriver.parseStagedNativePhoto({'ticket': 't1'}),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.unavailable,
          ),
        ),
      );
    });

    test('VaultStudioAndBackupRepository maps MissingPluginException safely', () async {
      final repo = VaultStudioAndBackupRepository(
        _NoopCatalogGateway(),
        mediaChannel: const MethodChannel('app.snapara/test_missing_media'),
      );
      await expectLater(
        repo.shareExportArtifact(
          const GeneratedExportArtifact(
            ticket: 'exp-1',
            byteCount: 10,
            mimeType: 'application/pdf',
          ),
        ),
        throwsA(
          isA<StorageException>().having(
            (e) => e.failure,
            'failure',
            StorageFailure.unavailable,
          ),
        ),
      );
    });
  });
}

final class _StalledAuthRepository implements AuthenticationRepository {
  final _uids = StreamController<String?>.broadcast();
  Completer<void> signInCompleter = Completer<void>();
  bool signOutShouldThrow = false;

  void emitUid(String? uid) => _uids.add(uid);

  @override
  Stream<String?> get accountChanges => _uids.stream;

  @override
  String? get currentEmail => 'alex@example.com';

  @override
  Future<bool> checkEmailVerification(String uid) async => true;

  @override
  Future<void> signIn(String email, String password) => signInCompleter.future;

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    if (signOutShouldThrow) {
      throw PlatformException(code: 'network-error');
    }
    _uids.add(null);
  }
}

final class _FakeBackupRepository implements BackupAndDeletionRepository {
  int pickSaveCalls = 0;
  int createBackupCalls = 0;
  bool diagnosticsShouldFail = false;
  Completer<void>? backupGate;

  @override
  Future<StorageDiagnostics> loadStorageDiagnostics() async {
    if (diagnosticsShouldFail) throw StateError('diag failed');
    return const StorageDiagnostics(
      originalsBytes: 0,
      thumbnailsBytes: 0,
      catalogBytes: 0,
      exportsVideoBytes: 0,
      exportsReportBytes: 0,
      tempBytes: 0,
      availableBytes: 1000,
      exportFiles: [],
    );
  }

  @override
  Future<String?> pickBackupSaveToken(String suggestedFileName) async {
    pickSaveCalls++;
    return 'doc://backup';
  }

  @override
  Future<EncryptedBackupReceipt> createEncryptedBackup({
    required String uriToken,
    required String password,
    required bool enableRecoveryKey,
  }) async {
    createBackupCalls++;
    await backupGate?.future;
    return EncryptedBackupReceipt(
      createdAt: DateTime.utc(2026, 6, 15),
      mediaCount: 3,
      byteCount: 4096,
    );
  }

  @override
  Future<void> clearExportCache() async {}

  @override
  Future<void> deleteExportFile(String ticket) async {}

  @override
  Future<String?> pickBackupOpenToken() async => null;

  @override
  Future<String?> pickZipSaveToken(String suggestedFileName) async => null;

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
    status: AccountDeletionStatus.requiresOnlineReauth,
    localVaultErased: false,
    backendRecordsErased: false,
  );
}

final class _FakeStudioRepository implements StudioRepository {
  Completer<void>? pdfGate;
  final List<SavedStudioProject> savedProjects = [];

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
      title: 'Reset',
      goalType: JourneyGoalType.strength,
      startedAt: DateTime.utc(2026, 6, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 6, 1),
      updatedAt: DateTime.utc(2026, 6, 1),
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
    profileSettings: const VaultProfileSettings(),
  );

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
    final saved = SavedStudioProject(
      id: id ?? 'proj-${savedProjects.length + 1}',
      journeyId: journeyId,
      kind: kind,
      title: title,
      configJson: configJson,
      status: status,
      createdAt: DateTime.utc(2026, 6, 15),
      updatedAt: DateTime.utc(2026, 6, 15),
    );
    savedProjects.add(saved);
    return saved;
  }

  @override
  Future<void> deleteSavedProject(String id) async {
    throw PlatformException(code: 'unavailable');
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
    await pdfGate?.future;
    return const GeneratedExportArtifact(
      ticket: 'exp-pdf-1',
      byteCount: 2048,
      mimeType: 'application/pdf',
    );
  }

  @override
  Future<void> cancelRender() async {
    throw StateError('no render');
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
  Future<void> shareExportArtifact(GeneratedExportArtifact artifact) async {
    throw PlatformException(code: 'share-failed');
  }

  @override
  Future<bool> saveExportArtifactToDevice(
    GeneratedExportArtifact artifact, {
    required String suggestedFileName,
  }) async => false;
}

final class _FakeJourneyRepository implements JourneyRepository {
  Completer<void>? createGate;
  int createCount = 0;

  @override
  Future<List<Journey>> listJourneys({bool includeArchived = true}) async => [
    Journey(
      id: 'j-1',
      title: 'First',
      goalType: JourneyGoalType.strength,
      startedAt: DateTime.utc(2026, 1, 1),
      durationDays: 90,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
      archived: false,
    ),
  ];

  @override
  Future<Journey> createJourney({
    required String title,
    required JourneyGoalType goalType,
    required DateTime startedAt,
    required int? durationDays,
    required bool enforceSingleActive,
  }) async {
    createCount++;
    await createGate?.future;
    return Journey(
      id: 'j-1',
      title: title,
      goalType: goalType,
      startedAt: startedAt,
      durationDays: durationDays,
      createdAt: startedAt,
      updatedAt: startedAt,
      archived: false,
    );
  }

  @override
  Future<Journey> updateJourney({
    required String id,
    required String title,
    required JourneyGoalType goalType,
    required int? durationDays,
  }) => throw UnimplementedError();

  @override
  Future<Journey> setArchived({
    required String id,
    required bool archived,
    required bool enforceSingleActive,
  }) => throw UnimplementedError();
}

final class _FakeLifestyleRepository implements LifestyleRepository {
  @override
  Future<LifestyleDayData> loadDay({
    required String journeyId,
    required DateTime day,
  }) async => const LifestyleDayData(
    nutrition: [],
    sleep: [],
    activities: [],
    habits: [],
  );

  @override
  Future<List<SleepEntry>> listSleepRange({
    required String journeyId,
    required DateTime start,
    required DateTime endExclusive,
  }) async => const [];

  @override
  Future<String> saveNutrition({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required MealSlot mealSlot,
    int? calories,
    int? proteinTenthsG,
    String? note,
  }) async {
    throw StateError('unexpected driver error');
  }

  @override
  Future<void> deleteNutrition(String id) async {}

  @override
  Future<String> saveSleep({
    String? id,
    required String journeyId,
    required DateTime sleepDate,
    required int durationMinutes,
    required int quality,
    String? note,
  }) async => 's1';

  @override
  Future<void> deleteSleep(String id) async {}

  @override
  Future<String> saveActivity({
    String? id,
    required String journeyId,
    required DateTime loggedAt,
    required ActivityKind activityType,
    required int durationMinutes,
    int? calories,
    String? note,
  }) async => 'a1';

  @override
  Future<void> deleteActivity(String id) async {}

  @override
  Future<String> createHabit({
    required String journeyId,
    required String title,
    required int targetPerDay,
  }) async => 'h1';

  @override
  Future<void> archiveHabit(String id) async {}

  @override
  Future<void> setHabitCount({
    required String habitId,
    required DateTime day,
    required int completedCount,
  }) async {}
}

final class _FakeProgressRepository implements ProgressRepository {
  @override
  Future<List<WeightRecord>> listWeights({
    required String journeyId,
    DateTime? from,
    DateTime? toExclusive,
  }) async => const [];

  @override
  Future<List<MeasurementRecord>> listMeasurements({
    required String journeyId,
    String? metricKey,
    DateTime? from,
    DateTime? toExclusive,
  }) async => const [];

  @override
  Future<String> saveWeight({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required int weightGrams,
    String? note,
  }) async {
    throw StateError('db error');
  }

  @override
  Future<void> deleteWeight(String id) async {}

  @override
  Future<String> saveMeasurement({
    String? id,
    required String journeyId,
    required DateTime recordedAt,
    required String metricKey,
    required int valueMillimeters,
    String? note,
  }) async => 'm1';

  @override
  Future<void> deleteMeasurement(String id) async {}
}

final class _FakeProductionCaptureRepository
    implements ProductionCaptureRepository {
  @override
  Future<Uint8List> archiveThumbnail(String originalId) async =>
      Uint8List.fromList([1, 2, 3]);

  @override
  Future<void> discard(NativePhoto photo) async {}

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
  Future<Uint8List> read(String id) async => Uint8List(0);

  @override
  Future<void> close() async {}

  @override
  Future<Uint8List> readOriginal(String id) async => Uint8List(0);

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

final class _NoopCatalogGateway implements PrivateCatalogGateway {
  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async => null;
}
