import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_components.dart';
import 'package:snapara_app/features/capture/data/android_camera_driver.dart';
import 'package:snapara_app/features/capture/data/android_capture_library.dart';
import 'package:snapara_app/features/capture/presentation/capture_lab.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets(
    'native synthetic camera commits an unchanged JPEG and releases its leases',
    (tester) async {
      final account = 'fixture-native-${DateTime.now().microsecondsSinceEpoch}';
      final library = AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
        environment: StorageEnvironment.syntheticTest,
        account: account,
      ));
      final camera = AndroidCameraDriver(library);
      const journey = 'fixture-native-verify';
      addTearDown(library.close);
      addTearDown(camera.close);

      Future<void> until(Finder finder) async {
        for (var step = 0; step < 120 && finder.evaluate().isEmpty; step++) {
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder.first);
        await tester.pump();
        await tester.tap(finder.first);
        await tester.pump();
      }

      Future<void> photo(String name) async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(tester.takeException(), isNull);
        await binding.takeScreenshot(name);
      }

      await tester.pumpWidget(
        CaptureLabApp(
          driver: camera,
          library: library,
          nativePicker: true,
          journey: journey,
          locale: const Locale('en'),
        ),
      );
      await binding.convertFlutterSurfaceToImage();
      final clock = Stopwatch()..start();
      await until(find.byType(Texture));
      final rearReady = clock.elapsedMilliseconds;
      expect(camera.texture!.mirror, isFalse);
      await photo('native-01-rear-camera');
      await tap(find.byTooltip('Front camera'));
      await until(find.byTooltip('Rear camera'));
      expect(camera.texture!.mirror, isTrue);
      await photo('native-02-front-camera');
      await tap(find.byTooltip('Capture controls'));
      await until(find.text('Five seconds'));
      await photo('native-03-controls');
      await tap(find.text('Five seconds'));
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Sample shutter'));
      await until(find.text('Cancel countdown'));
      await photo('native-04-countdown');
      await tap(find.text('Cancel countdown'));
      await until(find.byTooltip('Capture controls'));
      await tap(find.byTooltip('Capture controls'));
      await tap(find.text('Off'));
      await tap(find.byTooltip('Close'));
      clock.reset();
      await tap(find.byTooltip('Sample shutter'));
      await until(find.text('Review photo'));
      final reviewed = clock.elapsedMilliseconds;
      await photo('native-05-review');
      await tap(find.text('Retake'));
      await until(find.byType(Texture));
      await tap(find.byTooltip('Sample shutter'));
      await until(find.text('Review photo'));
      clock.reset();
      await tap(find.text('Save photo'));
      await until(find.text('Photo saved'));
      final saved = clock.elapsedMilliseconds;
      final archived = (await library.list(journey)).single;
      expect(archived.sha256, matches(RegExp(r'^[a-f0-9]{64}$')));
      final bytes = await library.read(archived.id);
      expect(bytes.take(2), orderedEquals([0xff, 0xd8]));
      expect(bytes.length, archived.byteCount);
      expect(await library.archiveThumbnail(archived.id), isNotEmpty);
      await photo('native-06-saved');

      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter;
      router.go('/camera');
      await until(find.byType(Texture));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(find.text('Camera paused'));
      expect(camera.texture, isNull);
      await photo('native-07-camera-interrupted');
      await tap(find.text('Open viewfinder'));
      await until(find.byType(Texture));
      await camera.close();
      await library.close();
      final inaccessible = AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
        environment: StorageEnvironment.syntheticPreview,
        account: account,
      ));
      addTearDown(inaccessible.close);
      await expectLater(
        inaccessible.read(archived.id),
        throwsA(isA<StorageException>()),
      );
      expect(await inaccessible.list(journey), isEmpty);
      await inaccessible.close();

      const storage = MethodChannel('app.snapara/private_storage_probe');
      final pss = await storage.invokeMethod<int>('readSyntheticCaptureMemory');
      debugPrint(
        'Phase 2F emulator rear ready ${rearReady}ms; shutter to review ${reviewed}ms; save to receipt ${saved}ms; sampled process PSS ${pss}KiB',
      );

      if (const bool.fromEnvironment('SNAPARA_VERIFY_PICKER')) {
        router.go('/intake');
        await until(find.text('Choose photos'));
        debugPrint('SNAPARA_PICKER_READY');
        await tap(find.widgetWithText(SnaparaAction, 'Choose photos'));
        for (
          var step = 0;
          step < 380 && find.text('Import selected').evaluate().isEmpty;
          step++
        ) {
          await tester.pump(const Duration(milliseconds: 70));
          await Future<void>.delayed(const Duration(milliseconds: 130));
        }
        expect(find.text('Import selected'), findsOneWidget);
        await photo('native-08-picker-selection');
        await tap(find.text('Import selected'));
        await until(find.text('View library'));
        await photo('native-09-picker-results');
        final records = await library.list(journey);
        final digests = records.map((record) => record.sha256).toSet();
        expect(
          digests,
          contains(
            '698094375833f26f89fe88b28b1fe5514cb8b7a224e3fa49c37b9d790ecad97d',
          ),
        );
        expect(
          digests,
          contains(
            'fafc2f216e9ebcb2936d4484d0513dcfc19486a4f7b893944c1ce1bfd4abcba2',
          ),
        );
        expect(records, hasLength(3));
        await tap(find.text('View library'));
        await until(find.text('Photo library'));
        await photo('native-10-library');
      }
    },
  );
}
