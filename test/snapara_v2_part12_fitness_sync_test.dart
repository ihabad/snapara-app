import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_fitness_dashboard_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_manual_entry_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_offline_sync_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_wearable_connection_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 12 — Fitness & Health Data (Screens 45–48)', () {
    testWidgets(
      'Screens 45–48 render, toggle periods/categories/permissions, show provenance & offline queue, and preserve 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.fitnessDashboard,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.fitnessDashboard,
              builder: (context, state) => const V2FitnessDashboardScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.manualEntry,
              builder: (context, state) => const V2ManualEntryScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.wearableConnection,
              builder: (context, state) => const V2WearableConnectionScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.offlineSync,
              builder: (context, state) => const V2OfflineSyncScreen(),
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

        // Screen 45 — Fitness Dashboard + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Fitness'), findsOneWidget);
        expect(find.text('Fitness Dashboard'), findsOneWidget);
        expect(find.text('186'), findsOneWidget);
        expect(find.text('78.4 kg'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.tap(find.text('Month'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Manual entries'));
        await tester.tap(find.text('Manual entries'));
        await tester.pumpAndSettle();

        // Screen 46 — Manual Entry
        expect(find.text('Add record'), findsOneWidget);
        expect(find.text('78.4 kg'), findsOneWidget);
        expect(find.text('Recorded by you'), findsOneWidget);
        expect(
          find.text('Manual records are labeled Recorded by you.'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Increase weight'));
        await tester.pumpAndSettle();
        expect(find.text('78.5 kg'), findsOneWidget);

        await tester.tap(find.text('Save record'));
        await tester.pumpAndSettle();

        // Screen 47 — Wearable Connection
        expect(find.text('Connect wearable'), findsOneWidget);
        expect(find.text('Supported wearable'), findsOneWidget);
        expect(find.text('1 Open your wearable app'), findsOneWidget);
        expect(find.text('Read only. Disconnect anytime.'), findsOneWidget);

        await tester.ensureVisible(find.text('Start connection'));
        await tester.tap(find.text('Start connection'));
        await tester.pumpAndSettle();

        // Screen 48 — Offline and Sync
        expect(find.text('Offline and Sync.'), findsOneWidget);
        expect(find.text('You are offline'), findsOneWidget);
        expect(find.text('Captures waiting'), findsOneWidget);
        expect(find.text('Records waiting'), findsOneWidget);
        expect(find.text('Film render waiting'), findsOneWidget);
        expect(find.text('Today 08:40'), findsOneWidget);
        expect(find.text('1.2 GB'), findsOneWidget);
        expect(
          find.text('Nothing is lost. Sync resumes when you reconnect.'),
          findsOneWidget,
        );
      },
    );
  });
}
