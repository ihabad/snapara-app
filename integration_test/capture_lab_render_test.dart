import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/capture/data/android_capture_library.dart';
import 'package:snapara_app/features/capture/domain/capture_media.dart';
import 'package:snapara_app/features/capture/presentation/capture_lab.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets(
    'render corrected camera, intake and archive from the isolated Android app',
    (tester) async {
      final repo = AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
        environment: StorageEnvironment.syntheticTest,
        account: 'fixture-revision-${DateTime.now().millisecondsSinceEpoch}',
      ));
      addTearDown(repo.close);

      Future<void> mount(
        CaptureDriver driver, {
        CaptureLabScene scene = CaptureLabScene.launcher,
        Locale locale = const Locale('en'),
        CaptureLibrary? library,
        String journey = 'fixture-phase2e',
        bool settle = true,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(
          CaptureLabApp(
            driver: driver,
            library: library ?? repo,
            locale: locale,
            initialScene: scene,
            journey: journey,
          ),
        );
        if (settle) await tester.pumpAndSettle();
      }

      Future<void> until(Finder target, {int count = 1}) async {
        for (
          var step = 0;
          step < 100 && target.evaluate().length < count;
          step++
        ) {
          await tester.pump(const Duration(milliseconds: 70));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        expect(target, findsAtLeast(count));
      }

      Future<void> snap(String name) async {
        // Let the live binding clear its test pointer overlay before capture.
        for (var frame = 0; frame < 3; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 160));
        expect(tester.takeException(), isNull);
        await binding.takeScreenshot(name);
      }

      Future<void> tap(Finder finder, {bool settle = true}) async {
        await tester.ensureVisible(finder.first);
        await tester.pump();
        await tester.tap(finder.first);
        if (settle) {
          await tester.pumpAndSettle();
        } else {
          await tester.pump();
        }
      }

      Finder photo(SamplePhoto photo) =>
          find.byKey(ValueKey<CaptureInput>(photo));
      Finder paintedThumbnails() => find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is ResizeImage &&
              (widget.image as ResizeImage).imageProvider is MemoryImage,
        ),
        matching: find.byWidgetPredicate(
          (widget) => widget is RawImage && widget.image != null,
        ),
      );
      GoRouter router() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter;
      Future<void> open(String route) async {
        router().go(route);
        await tester.pumpAndSettle();
      }

      await mount(SampleCamera());
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      for (final sample in SamplePhoto.values) {
        expect(
          (await rootBundle.load(sample.asset)).lengthInBytes,
          greaterThan(0),
        );
        await precacheImage(
          AssetImage(sample.asset),
          tester.element(find.byType(Scaffold)),
          onError: (error, stack) =>
              Error.throwWithStackTrace(error, stack ?? StackTrace.current),
        );
      }
      await snap('23-development-selector');
      await tap(find.text('Smart Camera'));
      expect(find.text('Magic Import'), findsNothing);
      expect(find.text('Photo library'), findsNothing);
      await snap('01-camera-permission');
      await open('/library');
      await until(find.text('No photos here yet'));
      await snap('02-library-empty');
      await tap(find.text('Add photos'));
      expect(find.text('0 selected'), findsOneWidget);
      await open('/camera');
      await tap(find.text('Open viewfinder'));
      final photoBounds = tester.getRect(
        find.byKey(const Key('viewfinder-image-bounds')),
      );
      expect(
        tester.getRect(find.byKey(const Key('viewfinder-grid'))),
        photoBounds,
      );
      expect(photoBounds.width / photoBounds.height, closeTo(.75, .01));
      await snap('03-viewfinder-manual');
      await tap(find.byTooltip('Capture controls'));
      await snap('04-camera-controls');
      await tap(find.text('Five seconds'));
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Sample shutter'));
      await until(find.text('Cancel countdown'));
      await snap('11-camera-countdown');
      await tap(find.text('Cancel countdown'));
      expect(find.text('Review photo'), findsNothing);
      await tap(find.byTooltip('Capture controls'));
      await tap(find.text('Off'));
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Sample shutter'));
      await until(find.text('Review photo'));
      await snap('05-photo-review');
      await tap(find.text('Save photo'));
      await until(find.text('Photo saved'));
      await open('/intake');
      await tap(photo(SamplePhoto.first));
      await tap(photo(SamplePhoto.second));
      expect(find.text('2 selected'), findsOneWidget);
      await snap('06-magic-import-selected');
      await tap(find.text('Import selected'));
      await until(find.text('Already in library'));
      expect(find.text('Imported'), findsOneWidget);
      await snap('13-magic-import-duplicate');

      for (var i = 0; i < 32; i++) {
        await repo.saveSample((
          photo: SamplePhoto.values[i % 2],
          journey: 'fixture-visual-${i ~/ 4}',
          pose: CapturePose.values[i % 4],
          takenAt: DateTime.utc(2026, 12, 8 - (i ~/ 4), 10 + i % 4),
        ));
      }
      await open('/library');
      await until(paintedThumbnails(), count: 2);
      await snap('07-library-populated');
      final newestPhoto = (await repo.list(null)).first;
      await tap(find.byKey(ValueKey(newestPhoto.id)));
      await until(
        find.descendant(
          of: find.byWidgetPredicate(
            (widget) => widget is Image && widget.image is MemoryImage,
          ),
          matching: find.byWidgetPredicate(
            (widget) => widget is RawImage && widget.image != null,
          ),
        ),
      );
      await snap('25-library-original');
      await tap(find.byTooltip('Close'));
      await tap(find.text('Select'));
      await tap(find.byKey(ValueKey(newestPhoto.id)));
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      await tap(find.text('Done'));
      await tester.enterText(find.byType(TextField).first, '2026-12-01');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await until(find.text('Tuesday, December 1, 2026'));
      await until(paintedThumbnails());
      await snap('26-library-search');

      await mount(
        SampleCamera(initial: CameraAccess.denied),
        scene: CaptureLabScene.camera,
      );
      await snap('08-camera-denied');
      await mount(
        SampleCamera(initial: CameraAccess.unavailable),
        scene: CaptureLabScene.camera,
      );
      await snap('09-camera-unavailable');
      await mount(
        SampleCamera(initial: CameraAccess.blocked),
        scene: CaptureLabScene.camera,
      );
      await snap('19-permission-blocked');

      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      try {
        await mount(
          SampleCamera(),
          locale: const Locale('th'),
          scene: CaptureLabScene.camera,
        );
        final words = AppLocalizations.of(
          tester.element(find.byType(Scaffold)),
        );
        expect(find.text(words.labPermission), findsOneWidget);
        await snap('10-permission-th-200');
        await tap(find.text(words.labOpen));
        await snap('22-viewfinder-th-200');
        await mount(
          SampleCamera(),
          locale: const Locale('vi'),
          scene: CaptureLabScene.library,
        );
        await until(paintedThumbnails());
        await snap('24-library-vi-200');
      } finally {
        dispatcher.clearTextScaleFactorTestValue();
      }

      await mount(
        SampleCamera(initial: CameraAccess.ready),
        scene: CaptureLabScene.camera,
      );
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(find.text('Camera paused'));
      await snap('12-camera-interrupted');

      final delayed = _DeferredCamera();
      await mount(delayed, scene: CaptureLabScene.camera, settle: false);
      await until(find.text('Starting camera'));
      await snap('14-camera-loading');
      delayed.resolve();
      await until(find.text('Open viewfinder'));

      final hold = Completer<void>();
      final saving = _ControlledLibrary(
        repo,
        hold: hold.future,
        failing: {SamplePhoto.second},
      );
      await mount(
        SampleCamera(initial: CameraAccess.ready),
        library: saving,
        scene: CaptureLabScene.camera,
      );
      await tap(find.byTooltip('Sample shutter'));
      await tap(find.text('Save photo'), settle: false);
      await until(find.text('Saving photo'));
      expect(find.text('Photo saved'), findsNothing);
      await snap('20-photo-saving');
      hold.complete();
      await until(find.text('Photo didn’t save'));
      expect(find.text('Retry save'), findsOneWidget);
      await snap('15-photo-save-recovery');

      final failing = _ControlledLibrary(
        repo,
        failing: SamplePhoto.values.toSet(),
      );
      await mount(
        SampleCamera(),
        library: failing,
        scene: CaptureLabScene.intake,
        journey: 'fixture-revision-failure',
      );
      await tap(photo(SamplePhoto.first));
      await tap(find.text('Import selected'));
      await until(find.text('Retry remaining'));
      await snap('16-magic-import-recovery');

      final wait = Completer<void>();
      final heldImport = _ControlledLibrary(repo, hold: wait.future);
      await mount(
        SampleCamera(),
        library: heldImport,
        scene: CaptureLabScene.intake,
        journey: 'fixture-revision-cancel',
      );
      await tap(photo(SamplePhoto.first));
      await tap(photo(SamplePhoto.second));
      await tap(find.text('Import selected'));
      await until(find.text('Pending'));
      await snap('17-magic-import-processing');
      await tap(find.text('Cancel'));
      wait.complete();
      await until(find.text('Skipped'));
      expect(find.text('Imported'), findsOneWidget);
      expect(await repo.list('fixture-revision-cancel'), hasLength(1));
      await snap('18-magic-import-cancelled');

      final partial = _ControlledLibrary(repo, failing: {SamplePhoto.second});
      await mount(
        SampleCamera(),
        library: partial,
        scene: CaptureLabScene.intake,
        journey: 'fixture-revision-partial',
      );
      await tap(photo(SamplePhoto.first));
      await tap(photo(SamplePhoto.second));
      await tap(find.text('Import selected'));
      await until(find.text('Some photos need attention'));
      expect(find.text('Imported'), findsOneWidget);
      await snap('21-magic-import-partial');
    },
  );
}

class _DeferredCamera implements CaptureDriver {
  final _decision = Completer<CameraAccess>();

  void resolve() => _decision.complete(CameraAccess.permission);

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) => _decision.future;

  @override
  Future<SamplePhoto> capture(CameraFacing facing) async => SamplePhoto.first;

  @override
  Future<void> close() async {}
}

class _ControlledLibrary implements CaptureLibrary {
  _ControlledLibrary(this._library, {this.hold, this.failing = const {}});

  final CaptureLibrary _library;
  final Future<void>? hold;
  final Set<SamplePhoto> failing;

  @override
  Future<void> close() => _library.close();

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) =>
      _library.list(journey, offset: offset);

  @override
  Future<Uint8List> read(String id) => _library.read(id);

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async {
    await hold;
    if (failing.contains(request.photo)) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return _library.saveSample(request);
  }
}
