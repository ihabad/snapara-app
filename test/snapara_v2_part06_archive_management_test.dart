import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_archive_search_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_capture_history_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_photo_metadata_edit_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_timeline_archive_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 06 — Archive Management (Screens 21–24)', () {
    testWidgets(
      'Screens 21–24 render, filter by category/pose, search archive, and preserve read-only Proof Seal on metadata edit',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.timelineArchive,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.timelineArchive,
              builder: (context, state) => const V2TimelineArchiveScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.captureHistory,
              builder: (context, state) => const V2CaptureHistoryScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.archiveSearch,
              builder: (context, state) => const V2ArchiveSearchScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.photoMetadataEdit,
              builder: (context, state) => const V2PhotoMetadataEditScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.photoDetail,
              builder: (context, state) =>
                  const Scaffold(body: Text('Photo Detail Stub')),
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

        // Screen 21 — Timeline Archive + 5-tab shell
        expect(find.text('Timeline'), findsOneWidget);
        expect(find.text('Your archive through time.'), findsOneWidget);
        expect(find.text('2026'), findsOneWidget);
        expect(find.text('Dec 2026'), findsOneWidget);
        expect(find.text('Weight recorded'), findsOneWidget);
        expect(find.text('Sleep Routine'), findsOneWidget);
        expect(find.text('16 sessions recorded'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.tap(find.text('Weight recorded'));
        await tester.pumpAndSettle();

        // Screen 22 — Capture History + pose filter
        expect(find.text('Capture history'), findsOneWidget);
        expect(find.text('23 Dec'), findsOneWidget);
        expect(find.text('16 Dec'), findsOneWidget);
        expect(find.text('Compare selected'), findsOneWidget);

        await tester.tap(find.text('Side').first);
        await tester.pumpAndSettle();
        expect(find.text('16 Dec'), findsOneWidget);
        expect(find.text('23 Dec'), findsNothing);

        // Navigate to Screen 23 via router
        router.go(SnaparaV2Routes.archiveSearch);
        await tester.pumpAndSettle();

        // Screen 23 — Archive Search
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Search'), findsOneWidget);
        expect(find.text('31'), findsOneWidget);
        expect(find.text('Recent'), findsOneWidget);
        expect(find.text('Consistency Chapter'), findsOneWidget);
        expect(find.text('Browse by year'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Film');
        await tester.pumpAndSettle();
        expect(find.text('48 Week Journey film'), findsOneWidget);
        expect(find.text('Front photo'), findsNothing);

        await tester.tap(find.text('48 Week Journey film'));
        await tester.pumpAndSettle();

        // Screen 24 — Photo Metadata Edit (non-destructive)
        expect(find.text('Edit details'), findsOneWidget);
        expect(find.text('Proof Seal verified'), findsOneWidget);
        expect(find.text('Originals preserved'), findsOneWidget);
        expect(find.text('Source'), findsOneWidget);
        expect(find.text('Snapara capture'), findsOneWidget);
        expect(find.text('Original file cannot be edited'), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);

        await tester.ensureVisible(find.text('Save details'));
        await tester.tap(find.text('Save details'));
        await tester.pumpAndSettle();
        expect(find.text('Photo Detail Stub'), findsOneWidget);
      },
    );
  });
}
