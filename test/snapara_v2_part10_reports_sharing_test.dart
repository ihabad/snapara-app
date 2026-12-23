import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_intelligence_report_builder_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_professional_sharing_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_report_detail_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_report_export_preview_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 10 — Reports & Professional Sharing (Screens 37–40)', () {
    testWidgets(
      'Screens 37–40 render, toggle inclusions/formats, show limitations, enforce opt-in sharing guard, and preserve 5-tab shell',
      (tester) async {
        String? reviewedRecipient;

        final router = GoRouter(
          initialLocation: SnaparaV2Routes.reportBuilder,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.reportBuilder,
              builder: (context, state) =>
                  const V2IntelligenceReportBuilderScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.reportDetail,
              builder: (context, state) => const V2ReportDetailScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.reportExportPreview,
              builder: (context, state) => const V2ReportExportPreviewScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.professionalSharing,
              builder: (context, state) => V2ProfessionalSharingScreen(
                onReviewShare: (email) => reviewedRecipient = email,
              ),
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

        // Screen 37 — Intelligence Report Builder + 5-tab shell
        expect(find.text('Build report'), findsOneWidget);
        expect(
          find.text('Evidence first, interpretation labeled.'),
          findsOneWidget,
        );
        expect(find.text('Limitations'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.ensureVisible(find.text('Generate report'));
        await tester.tap(find.text('Generate report'));
        await tester.pumpAndSettle();

        // Screen 38 — Report Detail
        expect(find.text('Chapter report'), findsOneWidget);
        expect(find.text('Sleep Routine'), findsOneWidget);
        expect(
          find.text('This report does not prove causation.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Export report'));
        await tester.tap(find.text('Export report'));
        await tester.pumpAndSettle();

        // Screen 39 — Report Export Preview
        expect(find.text('4 pages'), findsOneWidget);
        expect(find.text('Sleep Routine Report'), findsOneWidget);
        expect(find.text('PDF'), findsOneWidget);
        expect(find.text('CSV'), findsOneWidget);
        expect(find.text('Images'), findsOneWidget);
        expect(find.text('Review before sharing'), findsOneWidget);

        await tester.tap(find.text('CSV'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Share instead'));
        await tester.tap(find.text('Share instead'));
        await tester.pumpAndSettle();

        // Screen 40 — Professional Sharing (fail-closed without recipient)
        expect(find.text('Share a report'), findsOneWidget);
        expect(find.text('Nothing is shared until you confirm.'), findsOneWidget);
        expect(find.text('Expires in 7 days'), findsOneWidget);
        expect(find.text('Revoke anytime'), findsOneWidget);

        await tester.ensureVisible(find.text('Review share'));
        await tester.tap(find.text('Review share'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Enter a recipient email'),
          findsOneWidget,
        );
        expect(reviewedRecipient, isNull);

        await tester.enterText(find.byType(TextField), 'coach@example.com');
        await tester.ensureVisible(find.text('Review share'));
        await tester.tap(find.text('Review share'));
        await tester.pumpAndSettle();
        expect(reviewedRecipient, 'coach@example.com');
      },
    );
  });
}
