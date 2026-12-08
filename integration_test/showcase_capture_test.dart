import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/showcase/showcase_app.dart';
import 'package:snapara_app/main_showcase.dart' as showcase;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets('render each Phase 2B.1 composition on Android', (tester) async {
    showcase.runShowcase(reviewCapture: true);
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    const assets = [
      'assets/brand/snapara-symbol-white.png',
      'assets/showcase/fixture-1.jpg',
      'assets/showcase/fixture-2.jpg',
      'assets/showcase/providers/apple-white.png',
      'assets/showcase/providers/google-g.png',
    ];
    for (final path in assets) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      await precacheImage(
        AssetImage(path),
        tester.element(find.byType(Scaffold)),
        onError: (error, stack) =>
            Error.throwWithStackTrace(error, stack ?? StackTrace.current),
      );
    }
    await tester.pumpAndSettle();

    GoRouter router() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot(name);
    }

    const headings = [
      'Your life. Your progress. Your story.',
      'Welcome back.',
      'Today’s journey',
      'Progress',
      'Photo library',
      'Smart Camera',
      'Compare photos',
      'Lifestyle',
      'Reports & studio',
      'Profile & settings',
    ];
    for (final (index, scene) in ShowcaseScene.values.indexed) {
      router().go(scene.path);
      await tester.pumpAndSettle();
      expect(find.text('Synthetic preview'), findsOneWidget);
      expect(find.byTooltip('Preview screens'), findsNothing);
      expect(find.text(headings[index]), findsWidgets);
      final prefix = (index + 1).toString().padLeft(2, '0');
      await capture('$prefix-${scene.name}');
    }

    router().go(ShowcaseScene.compare.path);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side'));
    await capture('13-compare-side-by-side');
    await tester.tap(find.text('Ghost overlay'));
    await capture('14-compare-ghost');
    router().go(ShowcaseLibraryFixture.empty.path);
    await capture('15-library-empty');
    expect(find.text('No photos here yet'), findsOneWidget);
    router().go(ShowcaseLibraryFixture.sparse.path);
    await capture('16-library-sparse');
    expect(find.text('Dec 6'), findsOneWidget);
    await tester.tap(find.text('Dec 6'));
    await capture('17-library-original');

    final dispatcher = tester.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 2;
    try {
      router().go(ShowcaseScene.today.path);
      await capture('11-today-large-text');
      router().go(ShowcaseScene.signIn.path);
      await capture('18-sign-in-large-text');
    } finally {
      dispatcher.clearTextScaleFactorTestValue();
    }

    showcase.main();
    await tester.pumpAndSettle();
    expect(find.text('Development preview · Synthetic data'), findsOneWidget);
    expect(find.byTooltip('Preview screens'), findsOneWidget);
    router().go(ShowcaseScene.camera.path);
    await capture('19-camera-development');
  });
}
