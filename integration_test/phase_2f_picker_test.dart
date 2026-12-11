import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_components.dart';
import 'package:snapara_app/features/capture/data/android_capture_library.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/presentation/capture_lab.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets(
    'Android picker admits the approved JPEG and PNG without changing their bytes',
    (tester) async {
      final library = AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
        environment: StorageEnvironment.syntheticTest,
        account: 'fixture-picker-${DateTime.now().microsecondsSinceEpoch}',
      ));
      addTearDown(library.close);
      const journey = 'fixture-native-picker';

      Future<void> until(Finder finder, {int attempts = 120}) async {
        for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 70));
          await Future<void>.delayed(const Duration(milliseconds: 110));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tapAction(String name) async {
        final action = find.widgetWithText(SnaparaAction, name);
        await tester.ensureVisible(action);
        await tester.pump();
        await tester.tap(action);
        await tester.pump();
      }

      Future<void> capture(String name) async {
        for (var frame = 0; frame < 6; frame++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(tester.takeException(), isNull);
        await binding.takeScreenshot(name);
      }

      await tester.pumpWidget(
        CaptureLabApp(
          driver: SampleCamera(),
          library: library,
          nativePicker: true,
          locale: const Locale('en'),
          journey: journey,
          initialScene: CaptureLabScene.intake,
        ),
      );
      await binding.convertFlutterSurfaceToImage();
      await until(find.widgetWithText(SnaparaAction, 'Choose photos'));
      debugPrint('SNAPARA_PICKER_ONLY_READY');
      await tapAction('Choose photos');
      await until(find.text('2 selected'), attempts: 740);
      expect(find.text('Photo unavailable'), findsNothing);
      await capture('native-08-picker-selection');
      final clock = Stopwatch()..start();
      await tapAction('Import selected');
      await until(find.text('Import complete'));
      final imported = clock.elapsedMilliseconds;
      expect(find.text('Imported 2'), findsOneWidget);
      await capture('native-09-picker-results');

      final photos = await library.list(journey);
      final originals = {
        '698094375833f26f89fe88b28b1fe5514cb8b7a224e3fa49c37b9d790ecad97d':
            SamplePhoto.first.asset,
        'fafc2f216e9ebcb2936d4484d0513dcfc19486a4f7b893944c1ce1bfd4abcba2':
            'assets/showcase/fixture-target.png',
      };
      expect(
        photos.map((item) => item.sha256),
        unorderedEquals(originals.keys),
      );
      for (final photo in photos) {
        final fixture = await rootBundle.load(originals[photo.sha256]!);
        final original = fixture.buffer.asUint8List(
          fixture.offsetInBytes,
          fixture.lengthInBytes,
        );
        expect(await library.read(photo.id), orderedEquals(original));
        expect(await library.archiveThumbnail(photo.id), isNotEmpty);
      }
      await tapAction('View library');
      final thumbnails = find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.image != null,
      );
      await until(thumbnails);
      await capture('native-10-library');
      const storage = MethodChannel('app.snapara/private_storage_probe');
      final pss = await storage.invokeMethod<int>('readSyntheticCaptureMemory');
      debugPrint(
        'Phase 2F picker review-to-two-receipts: ${imported}ms; process PSS ${pss}KiB',
      );
    },
  );
}
