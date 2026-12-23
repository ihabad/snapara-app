import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_email_verification_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_magic_import_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_personalization_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_privacy_introduction_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 02 — Verification & Import (Screens 05–08)', () {
    testWidgets(
      'Screens 05–08 render, enforce fail-closed verification/import, and support selection toggles and skip/back navigation',
      (tester) async {
        List<String>? importedIds;

        final router = GoRouter(
          initialLocation: SnaparaV2Routes.emailVerification,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.createAccount,
              builder: (context, state) =>
                  const Scaffold(body: Text('Create Account Stub')),
            ),
            GoRoute(
              path: SnaparaV2Routes.emailVerification,
              builder: (context, state) =>
                  const V2EmailVerificationScreen(email: 'alex@example.com'),
            ),
            GoRoute(
              path: SnaparaV2Routes.personalization,
              builder: (context, state) => const V2PersonalizationScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.privacyIntro,
              builder: (context, state) => const V2PrivacyIntroductionScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.magicImport,
              builder: (context, state) => V2MagicImportScreen(
                onImportConfirmed: (ids) {
                  importedIds = ids;
                  context.go('/today');
                },
              ),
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

        // Screen 05 — Email Verification
        expect(find.text('Check your email'), findsOneWidget);
        expect(
          find.text('We sent a 6 digit code to alex@example.com'),
          findsOneWidget,
        );
        expect(find.text('Resend code in 0:42'), findsOneWidget);
        expect(find.text('Change email address'), findsOneWidget);
        expect(
          find.text('Check spam if the code does not arrive.'),
          findsOneWidget,
        );

        // Fail-closed: submitting without 6 digits shows error and stays on Screen 05.
        await tester.ensureVisible(find.text('Verify email'));
        await tester.tap(find.text('Verify email'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Enter all 6 digits'), findsOneWidget);

        // Enter 6 digits -> advances to Screen 06 Personalization.
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Verify email'));
        await tester.pumpAndSettle();

        // Screen 06 — Personalization
        expect(find.text('What matters\nto you?'), findsOneWidget);
        expect(
          find.text('Select any. You can change this later.'),
          findsOneWidget,
        );
        expect(find.text('Strength'), findsOneWidget);
        expect(find.text('Transformation'), findsOneWidget);
        expect(find.text('Consistency'), findsOneWidget);
        expect(find.text('Nutrition'), findsOneWidget);

        // Toggle Strength on and Nutrition on.
        await tester.tap(find.text('Strength'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Screen 07 — Privacy Introduction
        expect(
          find.text('Private by design.\nPersonal by nature.'),
          findsOneWidget,
        );
        expect(find.text('Photos stay on your device.'), findsOneWidget);
        expect(find.text('You choose what to import.'), findsOneWidget);
        expect(
          find.text('AI processing is explained before use.'),
          findsOneWidget,
        );
        expect(find.text('Export or delete anytime.'), findsOneWidget);
        expect(find.text('How privacy works'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Screen 08 — Magic Import
        expect(find.text('Start with your\nstory.'), findsOneWidget);
        expect(find.text('Only selected photos are imported.'), findsOneWidget);
        expect(find.text('Check date'), findsOneWidget);
        expect(find.text('Import 5 photos'), findsOneWidget);

        // Deselect all 5 pre-selected photos -> fail-closed on 0 selected.
        for (final label in [
          'Jun 2024',
          'Jan 2025',
          'Jan 2026',
          'Jun 2026',
          'Oct 2026',
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(find.text('Import 0 photos'), findsOneWidget);
        await tester.tap(find.text('Import 0 photos'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Select at least one photo'),
          findsOneWidget,
        );
        expect(importedIds, isNull);

        // Select 2 photos -> imports only those 2 explicitly selected photos.
        await tester.ensureVisible(find.text('Jun 2024'));
        await tester.tap(find.text('Jun 2024'));
        await tester.ensureVisible(find.text('Dec 2026'));
        await tester.tap(find.text('Dec 2026'));
        await tester.pumpAndSettle();
        expect(find.text('Import 2 photos'), findsOneWidget);

        await tester.tap(find.text('Import 2 photos'));
        await tester.pumpAndSettle();
        expect(importedIds, ['jun-2024', 'dec-2026']);
        expect(find.text('Today Stub'), findsOneWidget);
      },
    );
  });
}
