import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/capture/data/vault_capture_repository.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/presentation/production_capture_controller.dart';
import 'package:snapara_app/features/private_storage/data/android_private_vault.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/private_storage/presentation/private_vault_session_controller.dart';
import 'package:snapara_app/features/workspace/presentation/localized_domain_labels.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final _samplePng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _TransientLockVaultGateway implements PrivateVaultGateway {
  int openAttempts = 0;
  int lockedFailuresRemaining = 0;

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async => true;

  @override
  Future<void> clearOfflineGrant(String account) async {}

  @override
  Future<void> close() async {}

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() async => (
    journeyCount: 1,
    photoCount: 0,
    timelineEntryCount: 0,
  );

  @override
  Future<void> open(StorageIdentity identity) async {
    openAttempts++;
    if (lockedFailuresRemaining > 0) {
      lockedFailuresRemaining--;
      throw const StorageException(StorageFailure.locked);
    }
  }

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async => (
    credentialConfigured: true,
    deviceLocked: false,
    biometricOrCredentialAvailable: true,
    clock: (
      bootSession: 1,
      elapsed: const Duration(minutes: 2),
      wallTime: DateTime.utc(2026, 8, 1),
    ),
  );

  @override
  Future<Uint8List> readMedia(String id) async => Uint8List(0);

  @override
  Future<void> readOriginalToFile(String id, String destinationPath) async {}

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async => null;

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) async {}

  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) async =>
      const StoredMedia(id: 'o1', sha256: 'abc', byteCount: 1);

  @override
  Future<StoredMedia> saveOriginalFile(String path) async =>
      const StoredMedia(id: 'o1', sha256: 'abc', byteCount: 1);

  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) async =>
      const StoredMedia(id: 't1', sha256: 'def', byteCount: 1);
}

class _FakeThumbCaptureRepo implements ProductionCaptureRepository {
  @override
  Future<Uint8List> archiveThumbnail(String id) async => _samplePng;

  @override
  Future<void> close() async {}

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
  Future<Uint8List> read(String id) async => _samplePng;

  @override
  Future<Uint8List> readOriginal(String id) async => _samplePng;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Batch 2 recovery, bounded images, and ZIP EXIF warning', () {
    test(
      'retries open once on transient foreground lock when lockVaultOnAppOpen is disabled',
      () async {
        final gw = _TransientLockVaultGateway()..lockedFailuresRemaining = 1;
        final session = PrivateVaultSessionController(
          gw,
          observeAppLifecycle: true,
        );
        addTearDown(session.dispose);

        session.didChangeAppLifecycleState(AppLifecycleState.resumed);
        final overview = await session.openAndLoadOverview(
          uid: 'uidResumeTest123',
          isOnlineVerified: true,
          interactiveUnlock: false,
          promptTitle: 'Unlock',
          promptSubtitle: 'Verify',
          requireBiometricUnlock: false,
        );
        expect(overview.journeyCount, 1);
        expect(gw.openAttempts, 2);
        expect(session.isVaultOpen, isTrue);

        // Background transition still fails closed immediately without retry.
        session.didChangeAppLifecycleState(AppLifecycleState.paused);
        await expectLater(
          session.openAndLoadOverview(
            uid: 'uidResumeTest123',
            isOnlineVerified: true,
            interactiveUnlock: false,
            promptTitle: 'Unlock',
            promptSubtitle: 'Verify',
            requireBiometricUnlock: false,
          ),
          throwsA(
            isA<StorageException>().having(
              (e) => e.failure,
              'failure',
              StorageFailure.locked,
            ),
          ),
        );
      },
    );

    testWidgets('VaultPhotoThumbnail bounds raster decode with cacheWidth', (
      tester,
    ) async {
      final captureCtrl = ProductionCaptureController(_FakeThumbCaptureRepo());
      addTearDown(captureCtrl.dispose);

      final photo = CapturedPhoto(
        id: 'photo-1',
        journey: 'journey-1',
        pose: CapturePose.front,
        takenAt: DateTime.utc(2026, 8, 1),
        byteCount: _samplePng.length,
        sha256: 'deadbeef',
        orientation: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox(
              width: 180,
              height: 240,
              child: VaultPhotoThumbnail(
                capture: photo,
                controller: captureCtrl,
                semanticLabel: 'Front photo',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final imageWidget = tester.widget<Image>(find.byType(Image));
      final provider = imageWidget.image;
      expect(provider, isA<ResizeImage>());
      final resized = provider as ResizeImage;
      expect(resized.width, inInclusiveRange(128, 1024));
    });

    test('all 6 locales explicitly disclose EXIF & GPS metadata in ZIP export', () {
      for (final locale in const [
        Locale('en'),
        Locale('es'),
        Locale('id'),
        Locale('pt'),
        Locale('pt', 'BR'),
        Locale('th'),
        Locale('vi'),
      ]) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.zipExportWarningTitle, contains('EXIF'));
        expect(l10n.zipExportWarningTitle, contains('GPS'));
      }
    });
  });
}
