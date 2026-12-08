import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/core/widgets/snapara_fields.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/showcase/showcase_app.dart';

void main() {
  test('V5 text and action contrast meets 4.5 to 1', () {
    final colors = AppTheme.dark.colorScheme;
    for (final (foreground, background) in [
      (colors.onSurface, colors.surface),
      (colors.onSurfaceVariant, colors.surfaceContainerHigh),
      (colors.onPrimary, colors.primary),
    ]) {
      final lighter = foreground.computeLuminance();
      final darker = background.computeLuminance();
      final ratio = lighter > darker
          ? (lighter + .05) / (darker + .05)
          : (darker + .05) / (lighter + .05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets(
    'large text uses a week sheet and keeps every destination reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        const ShowcaseApp(initialScene: ShowcaseScene.today),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('This week'));
      await tester.tap(find.text('This week'));
      await tester.pumpAndSettle();
      expect(find.text('Week dates'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      final navigation = find.byType(SnaparaNavigation);
      expect(tester.getSize(navigation).height, lessThan(100));
      await tester.tap(
        find.descendant(of: navigation, matching: find.text('Today')),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Today',
        'Progress',
        'Capture',
        'Lifestyle',
        'Reports',
      ]) {
        expect(find.text(label), findsWidgets);
      }
      await tester.ensureVisible(find.text('Reports').last);
      await tester.tap(find.text('Reports').last);
      await tester.pumpAndSettle();
      expect(find.text('Reports & studio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sample sign-in validates, advances keyboard focus, and clears successful input',
    (tester) async {
      await tester.pumpWidget(
        const ShowcaseApp(initialScene: ShowcaseScene.signIn),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      final submit = find.text('Sign in');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a sample address ending in .test.'),
        findsOneWidget,
      );
      expect(find.text('Enter a password.'), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(fields.first, 'alex@example.test');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(fields.last).focusNode.hasFocus,
        isTrue,
      );
      await tester.enterText(fields.last, 'sample-password');
      final visibility = find.byTooltip('Show password');
      await tester.ensureVisible(visibility);
      await tester.tap(visibility);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(fields.last).obscureText, isFalse);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(fields.last).controller.text, isEmpty);
      expect(
        find.text('This sample action changes no account or device data.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'library filters, opens original frame, selects, and supports empty and sparse fixtures',
    (tester) async {
      await tester.pumpWidget(
        const ShowcaseApp(initialScene: ShowcaseScene.library),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dec 6'), findsOneWidget);
      expect(find.text('Nov 6'), findsOneWidget);
      await tester.tap(find.byTooltip('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This month'));
      await tester.pumpAndSettle();
      expect(find.text('Nov 6'), findsNothing);

      final firstPhoto = find.text('Dec 6');
      await tester.ensureVisible(firstPhoto);
      await tester.tap(firstPhoto);
      await tester.pumpAndSettle();
      expect(find.text('Original · Full frame'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Select'));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(firstPhoto);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Clear selected photos?'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      final search = find.descendant(
        of: find.byType(SnaparaField),
        matching: find.byType(EditableText),
      );
      await tester.enterText(search, 'no such date');
      await tester.pumpAndSettle();
      expect(find.text('No matching photos'), findsOneWidget);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      final router = app.routerConfig! as GoRouter;
      router.go(ShowcaseLibraryFixture.sparse.path);
      await tester.pumpAndSettle();
      expect(find.text('Nov 6'), findsNothing);
      expect(find.text('Dec 6'), findsOneWidget);
      router.go(ShowcaseLibraryFixture.empty.path);
      await tester.pumpAndSettle();
      expect(find.text('No photos here yet'), findsOneWidget);
    },
  );

  testWidgets('compare exposes dates and a step alternative to dragging', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ShowcaseApp(initialScene: ShowcaseScene.compare),
    );
    await tester.pumpAndSettle();
    final slider = find.byType(Slider);
    expect(tester.widget<Slider>(slider).value, .5);
    final step = find.byTooltip('Show more earlier photo');
    await tester.ensureVisible(step);
    await tester.tap(step);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, closeTo(.6, .001));
    final date = find.text('Nov 6');
    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();
    expect(find.text('Choose photo date'), findsOneWidget);
    expect(find.text('Sunday, December 6'), findsOneWidget);
  });

  testWidgets(
    'camera keeps manual capture reachable through the contextual controls',
    (tester) async {
      await tester.pumpWidget(
        const ShowcaseApp(initialScene: ShowcaseScene.camera),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnaparaNavigation), findsNothing);
      await tester.tap(find.byTooltip('Capture controls'));
      await tester.pumpAndSettle();
      expect(find.text('Ghost guide'), findsOneWidget);
      await tester.tap(find.text('Manual capture'));
      await tester.pumpAndSettle();
      expect(find.text('Sample shutter'), findsOneWidget);
      expect(
        find.text('This sample action changes no account or device data.'),
        findsOneWidget,
      );
    },
  );

  for (final (scene, locale) in [
    (ShowcaseScene.signIn, 'es'),
    (ShowcaseScene.library, 'th'),
    (ShowcaseScene.compare, 'vi'),
  ]) {
    testWidgets('$locale ${scene.name} remains scrollable at 200% text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ShowcaseApp(initialScene: scene, initialLocale: Locale(locale)),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -390),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'contextual capture keeps the originating destination on the back stack',
    (tester) async {
      await tester.pumpWidget(
        const ShowcaseApp(initialScene: ShowcaseScene.reports),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(find.text('Smart Camera'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Reports & studio'), findsOneWidget);
    },
  );

  testWidgets('reduced motion selects the nonanimated route', (tester) async {
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      const ShowcaseApp(initialScene: ShowcaseScene.today),
    );
    await tester.pumpAndSettle();
    final page = ModalRoute.of(tester.element(find.byType(SnaparaNavigation)))!;
    expect(page.settings, isA<NoTransitionPage<void>>());
  });

  for (final scene in ShowcaseScene.values) {
    testWidgets(
      '${scene.name} visible controls meet Android semantic and target guidelines',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(411, 924);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(ShowcaseApp(initialScene: scene));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
