import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/capture/domain/alignment.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/domain/capture_section.dart';
import 'package:snapara_app/features/capture/presentation/capture_lab.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

final class _FixtureBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => key.startsWith('assets/showcase/')
      ? ByteData.sublistView(File(key).readAsBytesSync())
      : rootBundle.load(key);
}

final class _Library implements CaptureLibrary {
  final saved = <CaptureRequest>[];
  Future<CapturedPhoto> Function(CaptureRequest)? saving;

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async {
    saved.add(request);
    if (saving != null) return saving!(request);
    return _photo(request);
  }

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) async =>
      [];
  @override
  Future<Uint8List> read(String id) async => Uint8List(0);
  @override
  Future<void> close() async {}
}

CapturedPhoto _photo(CaptureRequest request) => CapturedPhoto(
  id: 'test-original',
  sha256: 'test',
  byteCount: 3,
  takenAt: request.takenAt,
  pose: request.pose,
  orientation: 1,
);

CaptureRequest _request(SamplePhoto photo) => (
  photo: photo,
  journey: 'fixture-test',
  pose: CapturePose.front,
  takenAt: DateTime.utc(2026, 12, 8),
);

void main() {
  test(
    'permission restriction and unavailable camera preserve bounded states',
    () async {
      final denied = CaptureSession(
        SampleCamera(requested: CameraAccess.denied),
        _Library(),
        'fixture-test',
      );
      addTearDown(denied.dispose);
      await denied.initialize();
      expect(denied.stage, CaptureStage.permission);
      await denied.initialize(requestAccess: true);
      expect(denied.stage, CaptureStage.denied);
      await denied.shutter();
      expect(denied.pending, isNull);
      final blocked = CaptureSession(
        SampleCamera(requested: CameraAccess.blocked),
        _Library(),
        'fixture-test',
      );
      addTearDown(blocked.dispose);
      await blocked.initialize(requestAccess: true);
      expect(blocked.stage, CaptureStage.blocked);
      final unavailable = CaptureSession(
        SampleCamera(initial: CameraAccess.unavailable),
        _Library(),
        'fixture-test',
      );
      addTearDown(unavailable.dispose);
      await unavailable.initialize();
      expect(unavailable.stage, CaptureStage.unavailable);
    },
  );

  test('flip, four pose choices, manual capture and retake preserve only confirmed originals', () async {
    final library = _Library();
    final camera = CaptureSession(
      SampleCamera(initial: CameraAccess.ready),
      library,
      'fixture-test',
    );
    addTearDown(camera.dispose);
    await camera.initialize();
    await camera.flip();
    expect(camera.facing, CameraFacing.front);
    for (final pose in CapturePose.values) {
      camera.choosePose(pose);
      expect(camera.pose, pose);
    }
    await camera.shutter();
    expect(camera.pending?.photo, SamplePhoto.first);
    expect(library.saved, isEmpty);
    camera.retake();
    expect(camera.pending, isNull);
    await camera.shutter();
    await camera.save();
    expect(library.saved.single.pose, CapturePose.back);
    expect(camera.stage, CaptureStage.preview);
  });

  test(
    'interruption drops late timer and ignores stale save callbacks',
    () async {
      final tick = Completer<void>();
      final library = _Library();
      final camera = CaptureSession(
        SampleCamera(initial: CameraAccess.ready),
        library,
        'fixture-test',
        wait: (_) => tick.future,
      );
      addTearDown(camera.dispose);
      await camera.initialize();
      camera.setTimer(5);
      final shot = camera.shutter();
      expect(camera.seconds, 5);
      camera.interrupt();
      tick.complete();
      await shot;
      expect(camera.stage, CaptureStage.interrupted);
      expect(camera.pending, isNull);
      await camera.initialize();
      camera.setTimer(0);
      await camera.shutter();
      final result = Completer<CapturedPhoto>();
      library.saving = (_) => result.future;
      final save = camera.save();
      camera.interrupt();
      result.complete(_photo(_request(SamplePhoto.first)));
      await save;
      expect(camera.stage, CaptureStage.interrupted);
      expect(camera.saved, isNull);
    },
  );

  test('failed capture save keeps review for retry', () async {
    final library = _Library()
      ..saving = (_) async => throw StateError('fixture failure');
    final camera = CaptureSession(
      SampleCamera(initial: CameraAccess.ready),
      library,
      'fixture-test',
    );
    addTearDown(camera.dispose);
    await camera.initialize();
    await camera.shutter();
    await camera.save();
    expect(camera.stage, CaptureStage.failed);
    expect(camera.pending, isNotNull);
    library.saving = null;
    await camera.save();
    expect(camera.stage, CaptureStage.preview);
  });

  test('concurrent confirmation writes the pending capture once', () async {
    final result = Completer<CapturedPhoto>();
    final library = _Library()..saving = (_) => result.future;
    final camera = CaptureSession(
      SampleCamera(initial: CameraAccess.ready),
      library,
      'fixture-test',
    );
    addTearDown(camera.dispose);
    await camera.initialize();
    await camera.shutter();
    final save = camera.save();
    await camera.save();
    expect(library.saved, hasLength(1));
    result.complete(_photo(library.saved.single));
    await save;
    expect(camera.saved, isNotNull);
  });

  test('batch cancellation stops between durable items and the next attempt can run', () async {
    final queue = Completer<CapturedPhoto>();
    final library = _Library()..saving = (_) => queue.future;
    final batch = CaptureBatch(library);
    addTearDown(batch.dispose);
    final first = _request(SamplePhoto.first);
    final second = _request(SamplePhoto.second);
    final run = batch.start([first, second]);
    batch.cancel();
    queue.complete(_photo(first));
    await run;
    expect(library.saved, [first]);
    expect(batch.cancelled, isTrue);
    expect(batch.finished, 1);
    expect(batch.resultFor(SamplePhoto.first), ImportStatus.imported);
    expect(batch.resultFor(SamplePhoto.second), ImportStatus.skipped);
    await batch.retry();
    expect(library.saved, [first, second]);
    expect(batch.imported, 2);
    library.saving = (request) async {
      if (request.photo == SamplePhoto.first) {
        throw StateError('fixture failure');
      }
      return _photo(request);
    };
    await batch.start([first, second]);
    expect(batch.failed, 1);
    expect(batch.finished, 2);
    library.saving = null;
    await batch.retry();
    expect(library.saved.last, first);
    expect(batch.imported, 2);
    expect(batch.failed, 0);
  });

  test('alignment solves provided anchors and rejects invalid or low-confidence geometry', () {
    PoseAnchor point(double x, double y, [double confidence = .9]) =>
        (position: Offset(x, y), confidence: confidence);
    final source = (point(.25, .35), point(.65, .35));
    final target = (point(.30, .40), point(.74, .40));
    final transform = PhotoAlignment.estimate(source, target)!;
    expect(
      (transform.apply(source.$1.position) - target.$1.position).distance,
      lessThan(.0001),
    );
    expect(
      (transform.apply(source.$2.position) - target.$2.position).distance,
      lessThan(.0001),
    );
    expect(
      PhotoAlignment.estimate(source, (point(.3, .4, .6), target.$2)),
      isNull,
    );
    expect(
      PhotoAlignment.estimate(source, (point(double.nan, .4), target.$2)),
      isNull,
    );
    expect(PhotoAlignment.estimate(source, (target.$1, target.$1)), isNull);
    expect(
      PhotoAlignment.estimate(source, (point(.3, .4), point(.3, .85))),
      isNull,
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'capture permission and viewfinder fit ${locale.languageCode} and 200% text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          DefaultAssetBundle(
            bundle: _FixtureBundle(),
            child: CaptureLabApp(
              driver: SampleCamera(),
              library: _Library(),
              locale: locale,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final words = AppLocalizations.of(
          tester.element(find.byType(Scaffold)),
        );
        expect(find.text(words.labPermission), findsOneWidget);
        final open = find.text(words.labOpen);
        await tester.ensureVisible(open);
        await tester.pumpAndSettle();
        await tester.tap(open);
        await tester.pumpAndSettle();
        final shutter = find.byTooltip(words.showcaseSnapshot);
        await tester.ensureVisible(shutter);
        await tester.pumpAndSettle();
        expect(tester.getSize(shutter).shortestSide, greaterThanOrEqualTo(48));
        expect(
          tester.getRect(find.byKey(const Key('viewfinder-grid'))),
          tester.getRect(find.byKey(const Key('viewfinder-image-bounds'))),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('200% import uses vertically stacked accessible photo tiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _FixtureBundle(),
        child: CaptureLabApp(
          driver: SampleCamera(),
          library: _Library(),
          locale: const Locale('vi'),
          initialScene: CaptureLabScene.intake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey<CaptureInput>(SamplePhoto.first));
    final second = find.byKey(const ValueKey<CaptureInput>(SamplePhoto.second));
    expect(tester.getTopLeft(first).dx, tester.getTopLeft(second).dx);
    expect(
      tester.getBottomLeft(first).dy,
      lessThan(tester.getTopLeft(second).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
