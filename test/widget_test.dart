// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapara_app/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verify that our counter starts at 0.
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that our counter has incremented.
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  const locales = {
    'en': 'Increment',
    'es': 'Incrementar',
    'th': 'เพิ่มจำนวน',
    'id': 'Tambah hitungan',
    'vi': 'Tăng số đếm',
  };

  for (final entry in locales.entries) {
    testWidgets('Counter uses device locale ${entry.key}', (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [Locale(entry.key)];
      addTearDown(dispatcher.clearLocalesTestValue);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      final button = find.byTooltip(entry.value);
      expect(button, findsOneWidget);
      expect(Localizations.localeOf(tester.element(button)), Locale(entry.key));
      expect(
        MaterialLocalizations.of(tester.element(button)),
        isA<GlobalMaterialLocalizations>(),
      );
    });
  }

  testWidgets('System dark mode applies the V5 palette and keeps the count', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final action = find.byType(FloatingActionButton);
    expect(Theme.of(tester.element(action)).brightness, Brightness.light);
    await tester.tap(action);
    await tester.pumpAndSettle();

    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();

    final theme = Theme.of(tester.element(action));
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.surface, const Color(0xFF000000));
    expect(theme.colorScheme.surfaceContainer, const Color(0xFF1C1C1E));
    expect(theme.colorScheme.surfaceContainerHigh, const Color(0xFF2C2C2E));
    expect(theme.colorScheme.onSurface, const Color(0xFFF5F5F7));
    expect(theme.colorScheme.onSurfaceVariant, const Color(0xFFA1A1AA));
    expect(theme.colorScheme.outlineVariant, const Color(0xFF38383A));
    expect(theme.colorScheme.primary, const Color(0xFFCBF547));
    expect(
      theme.floatingActionButtonTheme.backgroundColor,
      theme.colorScheme.primary,
    );
    expect(
      theme.floatingActionButtonTheme.foregroundColor,
      theme.colorScheme.onPrimary,
    );
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('The counter stays usable in a small large-text layout', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 2.0;
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 240);
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1'), findsOneWidget);
  });
}
