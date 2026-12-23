import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_chapter_pause_extend_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_chapter_review_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_milestones_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_weekly_reflection_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 08 — Chapter Review & Reflection (Screens 29–32)', () {
    testWidgets(
      'Screens 29–32 render, show causation/evidence disclaimers, support reflection save, stepper updates, and 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.chapterReview,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.chapterReview,
              builder: (context, state) => const V2ChapterReviewScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.weeklyReflection,
              builder: (context, state) => const V2WeeklyReflectionScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.milestones,
              builder: (context, state) => const V2MilestonesScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.chapterPauseExtend,
              builder: (context, state) => const V2ChapterPauseExtendScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.chaptersHome,
              builder: (context, state) =>
                  const Scaffold(body: Text('Chapters Home Stub')),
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

        // Screen 29 — Chapter Review + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Completed chapter'), findsOneWidget);
        expect(find.text('Sleep Routine'), findsOneWidget);
        expect(find.text('Supported by available evidence'), findsOneWidget);
        expect(find.text('56 nights'), findsOneWidget);
        expect(find.text('This does not prove causation.'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.ensureVisible(find.text('View evidence'));
        await tester.tap(find.text('View evidence'));
        await tester.pumpAndSettle();

        // Screen 30 — Weekly Reflection
        expect(find.text('Weekly reflection'), findsOneWidget);
        expect(find.text('Week of 16 Dec.'), findsOneWidget);
        expect(find.text('What changed'), findsOneWidget);
        expect(find.text('Skip this week'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Felt stronger on Friday.',
        );
        await tester.ensureVisible(find.text('Save reflection'));
        await tester.tap(find.text('Save reflection'));
        await tester.pumpAndSettle();

        // Screen 31 — Milestones
        expect(find.text('Milestones'), findsOneWidget);
        expect(find.text('One year archive'), findsOneWidget);
        expect(find.text('First capture'), findsOneWidget);
        expect(find.text('UPCOMING'), findsOneWidget);
        expect(
          find.text('Milestones celebrate evidence, never pressure.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Create film'));
        await tester.tap(find.text('Create film'));
        await tester.pumpAndSettle();

        // Screen 32 — Chapter Pause and Extend
        expect(find.text('Adjust chapter'), findsOneWidget);
        expect(find.text('New total: 10 weeks'), findsOneWidget);
        expect(
          find.text(
            'Original protocol stays sealed. Changes are recorded as amendments.',
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(find.byTooltip('Increase weeks'));
        await tester.tap(find.byTooltip('Increase weeks'));
        await tester.pumpAndSettle();
        expect(find.text('New total: 11 weeks'), findsOneWidget);

        await tester.ensureVisible(find.text('Save adjustment'));
        await tester.tap(find.text('Save adjustment'));
        await tester.pumpAndSettle();
        expect(find.text('Chapters Home Stub'), findsOneWidget);
      },
    );
  });
}
