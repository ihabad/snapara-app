import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/showcase/showcase_app.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  for (final scene in ShowcaseScene.values) {
    testWidgets('${scene.name} is usable at 320×568 with 200% text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(ShowcaseApp(initialScene: scene));
      await tester.pumpAndSettle();

      expect(find.text('Development preview · Synthetic data'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final viewport = find.byType(SingleChildScrollView).first;
      await tester.drag(viewport, const Offset(0, -420));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final (language, expected, navLabel) in [
    ('en', 'Development preview · Synthetic data', 'Today'),
    ('es', 'Vista de desarrollo · Datos sintéticos', 'Hoy'),
    ('th', 'ตัวอย่างสำหรับนักพัฒนา · ข้อมูลสังเคราะห์', 'วันนี้'),
    ('id', 'Pratinjau pengembangan · Data sintetis', 'Hari ini'),
    ('vi', 'Bản xem trước phát triển · Dữ liệu tổng hợp', 'Hôm nay'),
  ]) {
    testWidgets('$language resolves copy, dates and navigation', (
      tester,
    ) async {
      await tester.pumpWidget(
        ShowcaseApp(
          initialScene: ShowcaseScene.today,
          initialLocale: Locale(language),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(expected), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text(navLabel),
        ),
        findsOneWidget,
      );
      final context = tester.element(find.byType(SnaparaNavigation));
      expect(Localizations.localeOf(context), Locale(language));
      final strings = AppLocalizations.of(context);
      expect(find.text(strings.showcaseJourneyDays(30, 90)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('preview directory opens all compositions without signing in', (
    tester,
  ) async {
    await tester.pumpWidget(const ShowcaseApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(2));
    await tester.tap(find.text('Continue with Apple'));
    await tester.pumpAndSettle();
    expect(
      find.text('This sample action changes no account or device data.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Preview screens'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Today’s journey'), findsOneWidget);
    expect(find.byType(SnaparaNavigation), findsOneWidget);
  });

  testWidgets('comparison selects synthetic rendering modes', (tester) async {
    await tester.pumpWidget(
      const ShowcaseApp(initialScene: ShowcaseScene.compare),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget);
    await tester.tap(find.text('Side by side'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.text('Ghost overlay'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigation labels, Android targets and selected semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const ShowcaseApp(initialScene: ShowcaseScene.today),
    );
    await tester.pumpAndSettle();
    final nav = find.byType(SnaparaNavigation);
    expect(
      tester.getSemantics(
        find.descendant(of: nav, matching: find.bySemanticsLabel('Today')),
      ),
      matchesSemantics(
        label: 'Today',
        isSelected: true,
        hasSelectedState: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared destination positions mirror for RTL reading order', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SnaparaNavigation(
                destinations: [
                  SnaparaDestination('أ', Icons.today, () {}),
                  SnaparaDestination('ب', Icons.insights, () {}),
                  SnaparaDestination('ج', Icons.camera, () {}),
                  SnaparaDestination('د', Icons.favorite_border, () {}),
                  SnaparaDestination('هـ', Icons.insert_chart, () {}),
                ],
                selectedIndex: 0,
                prominentIndex: 2,
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('أ')).dx,
      greaterThan(tester.getCenter(find.text('هـ')).dx),
    );
    expect(tester.takeException(), isNull);
  });
}
