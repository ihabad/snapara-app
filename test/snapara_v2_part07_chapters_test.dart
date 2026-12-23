import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_active_chapter_detail_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_chapter_templates_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_chapters_home_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_create_custom_chapter_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 07 — Chapters (Screens 25–28)', () {
    testWidgets(
      'Screens 25–28 render, update duration/schedule calculations, show non-punitive copy, and support pause/resume + 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.chaptersHome,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.chaptersHome,
              builder: (context, state) => const V2ChaptersHomeScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.chapterTemplates,
              builder: (context, state) => const V2ChapterTemplatesScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.createCustomChapter,
              builder: (context, state) => const V2CreateCustomChapterScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.activeChapterDetail,
              builder: (context, state) => const V2ActiveChapterDetailScreen(),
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

        // Screen 25 — Chapters Home + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Start with a question.'), findsOneWidget);
        expect(find.text('Consistency Chapter'), findsOneWidget);
        expect(find.text('5 of 8 weeks'), findsOneWidget);
        expect(find.text('Sleep Routine'), findsOneWidget);
        expect(find.text('Morning Walks'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsNWidgets(2));
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        // Resume paused chapter
        await tester.ensureVisible(find.text('Resume'));
        await tester.tap(find.text('Resume'));
        await tester.pumpAndSettle();

        // Navigate to Screen 26 — Chapter Templates
        await tester.ensureVisible(find.text('Create chapter'));
        await tester.tap(find.text('Create chapter'));
        await tester.pumpAndSettle();

        expect(find.text('Chapter Templates'), findsOneWidget);
        expect(find.text('Start a chapter'), findsOneWidget);
        expect(find.text('Strength Progress'), findsOneWidget);
        expect(find.text('Photo Journey'), findsOneWidget);
        expect(find.text('Create custom chapter'), findsOneWidget);

        await tester.ensureVisible(find.text('Create custom chapter'));
        await tester.tap(find.text('Create custom chapter'));
        await tester.pumpAndSettle();

        // Screen 27 — Create Custom Chapter
        expect(
          find.text('96 planned photographs · 48 weeks × 2 per week'),
          findsOneWidget,
        );
        expect(
          find.text('Plans, not requirements. Missed captures are never failures.'),
          findsOneWidget,
        );

        // Change duration to 12 weeks and schedule to 1 per week -> 12 planned
        await tester.ensureVisible(find.text('12'));
        await tester.tap(find.text('12'));
        await tester.ensureVisible(find.text('1 per week'));
        await tester.tap(find.text('1 per week'));
        await tester.pumpAndSettle();
        expect(
          find.text('12 planned photographs · 12 weeks × 1 per week'),
          findsOneWidget,
        );

        await tester.tap(find.text('Seal chapter'));
        await tester.pumpAndSettle();

        // Screen 28 — Active Chapter Detail
        expect(find.text('Active chapter'), findsOneWidget);
        expect(find.text('Week 5 of 8'), findsOneWidget);
        expect(find.text('62%'), findsOneWidget);
        expect(find.text('Protocol sealed'), findsOneWidget);
        expect(
          find.text('Original question and schedule preserved'),
          findsOneWidget,
        );
        expect(find.text('W1'), findsOneWidget);
        expect(find.text('W8'), findsOneWidget);

        // Toggle Pause chapter -> badge switches to Paused
        await tester.ensureVisible(find.text('Pause chapter'));
        await tester.tap(find.text('Pause chapter'));
        await tester.pumpAndSettle();
        expect(find.text('Paused'), findsOneWidget);
      },
    );
  });
}
