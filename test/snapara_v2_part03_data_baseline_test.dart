import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_baseline_setup_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_connect_health_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_health_connection_detail_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_import_review_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 03 — Data Connection & Baseline (Screens 09–12)', () {
    testWidgets(
      'Screens 09–12 render, support duplicate/date review, health toggles, 5-tab shell, and baseline inputs',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.importReview,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.importReview,
              builder: (context, state) => const V2ImportReviewScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.connectHealth,
              builder: (context, state) => const V2ConnectHealthScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.healthDetail,
              builder: (context, state) =>
                  const V2HealthConnectionDetailScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.baselineSetup,
              builder: (context, state) => const V2BaselineSetupScreen(),
            ),
            GoRoute(
              path: '/today',
              builder: (context, state) =>
                  const Scaffold(body: Text('Today Stub')),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await tester.pumpAndSettle();

        // Screen 09 — Import Review
        expect(find.text('Review import'), findsOneWidget);
        expect(find.text('5 photos selected'), findsOneWidget);
        expect(find.text('Possible duplicate'), findsOneWidget);
        expect(find.text('Check date'), findsOneWidget);
        expect(find.text('Originals preserved'), findsOneWidget);
        expect(find.text('Import 5 photos'), findsOneWidget);

        // Remove one duplicate -> count drops to 4.
        await tester.ensureVisible(find.text('Remove one'));
        await tester.tap(find.text('Remove one'));
        await tester.pumpAndSettle();
        expect(find.text('4 photos selected'), findsOneWidget);
        expect(find.text('Import 4 photos'), findsOneWidget);

        // Tap Change on date check -> updates date & clears Needs review.
        await tester.ensureVisible(find.text('Change'));
        await tester.tap(find.text('Change'));
        await tester.pumpAndSettle();
        expect(find.text('15 Jun 2025'), findsOneWidget);

        await tester.tap(find.text('Import 4 photos'));
        await tester.pumpAndSettle();

        // Screen 10 — Connect Health
        expect(find.text('Connect your\nrecords.'), findsOneWidget);
        expect(find.text('Read only. Disconnect anytime.'), findsOneWidget);
        expect(find.text('Apple Health'), findsOneWidget);
        expect(find.text('Not connected'), findsOneWidget);
        expect(find.text('Supported wearable'), findsOneWidget);

        // Toggle Activity switch off.
        await tester.tap(find.byType(Switch).first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Connect Apple Health'));
        await tester.pumpAndSettle();

        // Screen 11 — Health Connection Detail + 5-tab bottom shell
        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('Read only'), findsOneWidget);
        expect(find.text('Last sync: Today 09:12'), findsOneWidget);
        expect(find.text('Permissions'), findsOneWidget);
        expect(find.text('Source priority'), findsOneWidget);
        expect(find.text('Manual entry'), findsOneWidget);
        expect(
          find.text('Snapara never writes to Apple Health without permission.'),
          findsOneWidget,
        );
        // Confirmed 5-tab shell presence
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        // Toggle Weight source priority from Manual entry -> Apple Health.
        await tester.ensureVisible(find.text('Manual entry'));
        await tester.tap(find.text('Manual entry'));
        await tester.pumpAndSettle();
        expect(find.text('Manual entry'), findsNothing);

        // Advance to Screen 12 via Sync now.
        await tester.ensureVisible(find.text('Sync now'));
        await tester.tap(find.text('Sync now'));
        await tester.pumpAndSettle();

        // Screen 12 — Baseline Setup
        expect(find.text('Your starting point.'), findsOneWidget);
        expect(find.text('Everything here is optional.'), findsOneWidget);
        expect(find.text('Add a first photo'), findsOneWidget);
        expect(find.text('Weight kg'), findsOneWidget);
        expect(find.text('Height cm'), findsOneWidget);
        expect(find.text('Build consistency'), findsOneWidget);
        expect(find.text('Improve fitness'), findsOneWidget);
        expect(find.text('Maintain routine'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), '72.5');
        await tester.enterText(fields.at(1), '178');
        await tester.ensureVisible(find.text('Improve fitness'));
        await tester.tap(find.text('Improve fitness'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Enter Snapara'));
        await tester.pumpAndSettle();
        expect(find.text('Today Stub'), findsOneWidget);
      },
    );
  });
}
