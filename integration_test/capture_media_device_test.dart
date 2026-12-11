import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snapara_app/features/capture/data/android_capture_library.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android media preserves originals and traces native fixture cost',
    (_) async {
      const channel = MethodChannel('app.snapara/private_storage_probe');
      final cameras = await channel.invokeMapMethod<String, bool>(
        'readSyntheticCameraCapabilities',
      );
      expect(cameras?.keys, unorderedEquals(['front', 'rear']));
      expect(
        await channel.invokeMethod<bool>('verifySyntheticCaptureTransforms'),
        isTrue,
      );
      final initialPss = (await channel.invokeMethod<int>(
        'readSyntheticCaptureMemory',
      ))!;
      var maximumPss = initialPss;
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final store = AndroidPrivateStorageProbe();
      final library = AndroidCaptureLibrary(store, (
        environment: StorageEnvironment.syntheticTest,
        account: 'fixture-capture-$stamp',
      ));
      addTearDown(library.close);
      final bytes = await rootBundle.load(SamplePhoto.first.asset);
      final sample = bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      final date = DateTime.utc(2026, 12, 8, 10);
      final timings = <int>[];
      CapturedPhoto? saved;
      final poses = CapturePose.values;
      for (var i = 0; i < 32; i++) {
        final timer = Stopwatch()..start();
        saved = await library.saveSample((
          photo: SamplePhoto.first,
          journey: 'fixture-bench-${i ~/ 4}',
          pose: poses[i % 4],
          takenAt: date.add(Duration(minutes: i)),
        ));
        expect(saved.thumbnail, isNotNull);
        expect(
          saved.sha256,
          '698094375833f26f89fe88b28b1fe5514cb8b7a224e3fa49c37b9d790ecad97d',
        );
        timings.add(timer.elapsedMilliseconds);
        if ((i + 1) % 8 == 0) {
          final samplePss = (await channel.invokeMethod<int>(
            'readSyntheticCaptureMemory',
          ))!;
          if (samplePss > maximumPss) maximumPss = samplePss;
        }
      }
      final last = saved!;
      expect(await library.read(last.id), orderedEquals(sample));
      final thumb = await library.read(last.thumbnail!);
      final codec = await instantiateImageCodec(thumb);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, lessThanOrEqualTo(240));
      expect(frame.image.height, lessThanOrEqualTo(240));
      frame.image.dispose();
      codec.dispose();
      final archiveBytes = await library.archiveThumbnail(last.id);
      final archiveCodec = await instantiateImageCodec(archiveBytes);
      final archiveFrame = await archiveCodec.getNextFrame();
      expect([
        archiveFrame.image.width,
        archiveFrame.image.height,
      ], contains(512));
      archiveFrame.image.dispose();
      archiveCodec.dispose();
      expect(await library.read(last.id), orderedEquals(sample));
      final duplicate = await library.saveSample((
        photo: SamplePhoto.first,
        journey: 'fixture-bench-7',
        pose: CapturePose.back,
        takenAt: date,
      ));
      expect(duplicate.duplicate, isTrue);
      expect(duplicate.id, last.id);
      expect(duplicate.takenAt, last.takenAt);
      final page = await library.list('fixture-bench-7');
      expect(page.map((photo) => photo.pose), poses.reversed);
      expect(await library.list('fixture-bench-7', offset: 4), isEmpty);
      final newest = await library.list(null);
      final older = await library.list(null, offset: newest.length);
      expect(newest, hasLength(16));
      expect(older, hasLength(16));
      expect(newest.first.id, last.id);
      expect(
        [...newest, ...older].map((photo) => photo.id).toSet(),
        hasLength(32),
      );
      expect(await library.list(null, offset: 32), isEmpty);
      await expectLater(
        store.importCaptureFixture(
          slot: 3,
          journey: 'fixture-bench-7',
          takenAt: date,
          pose: CapturePose.back.name,
        ),
        throwsA(
          isA<StorageException>().having(
            (error) => error.failure,
            'failure',
            StorageFailure.invalidMedia,
          ),
        ),
      );
      await library.close();
      expect((await library.list('fixture-bench-7')).first.id, last.id);
      await library.close();

      final otherAccount = AndroidCaptureLibrary(store, (
        environment: StorageEnvironment.syntheticTest,
        account: 'fixture-other-$stamp',
      ));
      final other = AndroidCaptureLibrary(store, (
        environment: StorageEnvironment.syntheticPreview,
        account: 'fixture-capture-$stamp',
      ));
      for (final isolated in [otherAccount, other]) {
        addTearDown(isolated.close);
        expect(await isolated.list('fixture-bench-7'), isEmpty);
        expect(await isolated.list(null), isEmpty);
        await expectLater(
          isolated.read(last.id),
          throwsA(
            isA<StorageException>().having(
              (error) => error.failure,
              'failure',
              StorageFailure.missing,
            ),
          ),
        );
        await isolated.close();
      }

      timings.sort();
      // ignore: avoid_print
      print(
        'Phase 2E native JPEG+vault synthetic sample: 32, p50=${timings[15]}ms p95=${timings[30]}ms; '
        'PSS initial/max $initialPss/$maximumPss KiB; camera metadata=$cameras',
      );
    },
  );
}
