import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_accessibility_settings_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_appearance_settings_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_storage_management_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_units_language_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

Widget _wrapRouter(String initialLocation) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: SnaparaV2Routes.unitsLanguage,
        builder: (context, state) => const V2UnitsLanguageScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.storageManagement,
        builder: (context, state) => const V2StorageManagementScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.accessibilitySettings,
        builder: (context, state) => const V2AccessibilitySettingsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.appearanceSettings,
        builder: (context, state) => const V2AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.exportDelete,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('ExportDeleteTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.privacySettings,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('PrivacySettingsTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.mirrorHome,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('MirrorTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.smartCapture,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('CaptureTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.chaptersHome,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('ChaptersTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.intelligenceHome,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('IntelligenceTarget'))),
      ),
      GoRoute(
        path: SnaparaV2Routes.meVault,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('MeTarget'))),
      ),
    ],
  );

  return MaterialApp.router(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  testWidgets(
    'Part 16 Screens 61–64 render with settings controls, guardrails, and 5-tab shell',
    (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Screen 61 — Units and Language
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.unitsLanguage));
      await tester.pumpAndSettle();

      expect(find.text('Units and Language'), findsOneWidget);
      expect(find.text('Metric'), findsOneWidget);
      expect(find.text('Imperial'), findsOneWidget);
      expect(find.text('kg'), findsOneWidget);
      expect(find.text('cm'), findsOneWidget);
      expect(find.text('km'), findsOneWidget);
      expect(
        find.text(
          'Language changes apply immediately. Reports keep their original language.',
        ),
        findsOneWidget,
      );

      // Switch to Imperial
      await tester.tap(find.text('Imperial'));
      await tester.pumpAndSettle();
      expect(find.text('lb'), findsOneWidget);
      expect(find.text('ft / in'), findsOneWidget);
      expect(find.text('mi'), findsOneWidget);

      // Select Spanish
      await tester.tap(find.text('Spanish'));
      await tester.pumpAndSettle();

      // 5-tab shell present
      expect(find.text('Mirror'), findsOneWidget);
      expect(find.text('Capture'), findsOneWidget);
      expect(find.text('Chapters'), findsOneWidget);
      expect(find.text('Intelligence'), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);

      // Screen 62 — Storage Management
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.storageManagement));
      await tester.pumpAndSettle();

      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('1.2 GB'), findsOneWidget);
      expect(find.text('Original photos'), findsOneWidget);
      expect(find.text('820 MB'), findsOneWidget);
      expect(find.text('30 MB'), findsOneWidget);
      expect(
        find.text('Originals are never deleted to free cache.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Clear cache'));
      await tester.tap(find.text('Clear cache'));
      await tester.pumpAndSettle();
      expect(find.text('0 MB'), findsOneWidget);
      expect(find.text('820 MB'), findsOneWidget);

      // Screen 63 — Accessibility Settings
      await tester.pumpWidget(
        _wrapRouter(SnaparaV2Routes.accessibilitySettings),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('Make Snapara work your way.'), findsOneWidget);
      expect(find.text('Text size'), findsOneWidget);
      expect(find.text('Reduce motion'), findsOneWidget);
      expect(find.text('High contrast'), findsOneWidget);
      expect(find.text('Your progress, clearly readable.'), findsOneWidget);
      expect(find.text('Sample button'), findsOneWidget);
      expect(find.text('Charts include text alternatives.'), findsOneWidget);

      // Screen 64 — Appearance Settings
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.appearanceSettings));
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Subtle'), findsOneWidget);
      expect(find.text('Balanced'), findsOneWidget);
      expect(find.text('Bold'), findsOneWidget);
      expect(
        find.text('Snapara identity colors stay consistent.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Bold'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
    },
  );
}
