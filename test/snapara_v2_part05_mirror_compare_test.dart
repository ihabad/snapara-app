import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_compare_date_picker_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_compare_noise_floor_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_mirror_home_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_photo_detail_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 05 — Mirror & Comparison (Screens 17–20)', () {
    testWidgets(
      'Screens 17–20 render, support date selection, display noise-floor caveat, and preserve 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.mirrorHome,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.mirrorHome,
              builder: (context, state) => const V2MirrorHomeScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.compareDatePicker,
              builder: (context, state) => const V2CompareDatePickerScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.compareNoiseFloor,
              builder: (context, state) => const V2CompareNoiseFloorScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.photoDetail,
              builder: (context, state) => const V2PhotoDetailScreen(),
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

        // Screen 17 — Mirror Home + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('SNAPARA'), findsOneWidget);
        expect(find.text('Demo archive'), findsOneWidget);
        expect(find.text('2024'), findsOneWidget);
        expect(find.text('2025'), findsOneWidget);
        expect(find.text('2026'), findsOneWidget);
        expect(find.text('4 sessions'), findsOneWidget);
        expect(find.text('Mirror'), findsNWidgets(2));
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.ensureVisible(find.text('Compare'));
        await tester.tap(find.text('Compare'));
        await tester.pumpAndSettle();

        // Screen 18 — Compare Date Picker
        expect(find.text('Choose comparison'), findsOneWidget);
        expect(
          find.text('Comparable photos give clearer evidence.'),
          findsOneWidget,
        );
        expect(find.text('12 Jan 2024'), findsOneWidget);
        expect(find.text('23 Dec 2026'), findsOneWidget);
        expect(find.text('Quality preview'), findsOneWidget);

        // Select day 30 in the compact calendar -> updates B date label.
        await tester.ensureVisible(find.text('30'));
        await tester.tap(find.text('30'));
        await tester.pumpAndSettle();
        expect(find.text('30 Dec 2026'), findsOneWidget);

        await tester.ensureVisible(find.text('Compare photos'));
        await tester.tap(find.text('Compare photos'));
        await tester.pumpAndSettle();

        // Screen 19 — Compare and Noise Floor
        expect(find.text('Same framing, real records.'), findsOneWidget);
        expect(find.text('Imported photo'), findsOneWidget);
        expect(find.text('Snapara capture'), findsOneWidget);
        expect(find.text('Comparison quality'), findsOneWidget);
        expect(find.text('Conditions consistent'), findsOneWidget);
        expect(
          find.text('Photos alone do not prove body composition change.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Create film'));
        await tester.tap(find.text('Create film'));
        await tester.pumpAndSettle();

        // Screen 20 — Photo Detail
        expect(find.text('23 Dec 2026'), findsOneWidget);
        expect(find.text('Morning'), findsOneWidget);
        expect(find.text('Front'), findsOneWidget);
        expect(find.text('Proof Seal verified'), findsOneWidget);
        expect(find.text('Originals preserved'), findsOneWidget);
        expect(find.text('Chapter'), findsOneWidget);
        expect(find.text('Note'), findsOneWidget);
        expect(find.text('Compare'), findsOneWidget);
        expect(find.text('Hide'), findsOneWidget);
        expect(find.text('Share'), findsOneWidget);
      },
    );
  });
}
