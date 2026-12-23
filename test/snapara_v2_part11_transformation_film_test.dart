import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_create_transformation_film_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_film_library_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_film_preview_export_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_film_style_music_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 11 — Transformation Film (Screens 41–44)', () {
    testWidgets(
      'Screens 41–44 render, toggle photo/style/music/closing-frame controls, show non-auto-publish notice, and preserve 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.createTransformationFilm,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.createTransformationFilm,
              builder: (context, state) =>
                  const V2CreateTransformationFilmScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.filmStyleMusic,
              builder: (context, state) => const V2FilmStyleMusicScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.filmPreviewExport,
              builder: (context, state) => const V2FilmPreviewExportScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.filmLibrary,
              builder: (context, state) => const V2FilmLibraryScreen(),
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

        // Screen 41 — Create Transformation Film
        expect(find.text('Create film'), findsOneWidget);
        expect(find.text('48 Week Journey'), findsOneWidget);
        expect(find.text('24 photos selected'), findsOneWidget);
        expect(find.text('AI Auto'), findsOneWidget);
        expect(find.text('Manual'), findsOneWidget);
        expect(find.text('AI + Edit'), findsOneWidget);
        expect(find.text('Made with Snapara closing frame'), findsOneWidget);

        await tester.tap(find.text('Manual'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Cinematic'));
        await tester.tap(find.text('Cinematic'));
        await tester.pumpAndSettle();

        // Screen 42 — Film Style and Music
        expect(find.text('Style and music'), findsOneWidget);
        expect(find.text('Cinematic'), findsOneWidget);
        expect(find.text('Minimal'), findsOneWidget);
        expect(find.text('Documentary'), findsOneWidget);
        expect(find.text('Original score'), findsOneWidget);
        expect(find.text('Calm piano'), findsOneWidget);
        expect(find.text('No music'), findsOneWidget);
        expect(find.text('Date captions'), findsOneWidget);

        await tester.tap(find.text('Minimal'));
        await tester.ensureVisible(find.text('Calm piano'));
        await tester.tap(find.text('Calm piano'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Preview film'));
        await tester.pumpAndSettle();

        // Screen 43 — Film Preview and Export
        expect(find.text('Preview'), findsOneWidget);
        expect(find.text('Your journey.\nYour story.'), findsOneWidget);
        expect(find.text('1080 x 1920'), findsOneWidget);
        expect(find.text('30 fps'), findsOneWidget);
        expect(find.text('Ready'), findsOneWidget);
        expect(find.text('Reels'), findsOneWidget);
        expect(find.text('TikTok'), findsOneWidget);
        expect(find.text('Shorts'), findsOneWidget);
        expect(
          find.text(
            'You choose where to share. Nothing is published automatically.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Save film'));
        await tester.pumpAndSettle();

        // Screen 44 — Film Library + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Films'), findsOneWidget);
        expect(find.text('Your journey in motion'), findsOneWidget);
        expect(find.text('48 Week Journey'), findsOneWidget);
        expect(find.text('Draft'), findsOneWidget);
        expect(find.text('68%'), findsOneWidget);
        expect(find.text('Completed Nov 2026'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);
      },
    );
  });
}
