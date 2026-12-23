import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_evidence_answer_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_insufficient_evidence_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_intelligence_home_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_voice_intelligence_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 09 — Intelligence (Screens 33–36)', () {
    testWidgets(
      'Screens 33–36 render, display evidence labels, voice scope notice, fail-closed abstention, and 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.intelligenceHome,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.intelligenceHome,
              builder: (context, state) => const V2IntelligenceHomeScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.voiceIntelligence,
              builder: (context, state) => const V2VoiceIntelligenceScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.evidenceAnswer,
              builder: (context, state) => const V2EvidenceAnswerScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.insufficientEvidence,
              builder: (context, state) => const V2InsufficientEvidenceScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.smartCapture,
              builder: (context, state) =>
                  const Scaffold(body: Text('Smart Capture Stub')),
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

        // Screen 33 — Intelligence Home + evidence legend + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Answers from your evidence.'), findsOneWidget);
        expect(find.text('Recorded'), findsOneWidget);
        expect(find.text('Calculated'), findsOneWidget);
        expect(find.text('Observed'), findsOneWidget);
        expect(find.text('Interpreted'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsNWidgets(2));
        expect(find.text('Me'), findsOneWidget);

        await tester.tap(find.byTooltip('Voice Intelligence'));
        await tester.pumpAndSettle();

        // Screen 34 — Voice Intelligence
        expect(find.text('Voice Intelligence'), findsOneWidget);
        expect(find.text('Listening.'), findsOneWidget);
        expect(
          find.text('Voice is processed only for this question.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Ask'));
        await tester.tap(find.text('Ask'));
        await tester.pumpAndSettle();

        // Screen 35 — Evidence Answer
        expect(find.text('ANSWER'), findsOneWidget);
        expect(find.text('Mar to May 2026.'), findsOneWidget);
        expect(find.text('WEEKLY SESSIONS'), findsOneWidget);
        expect(find.text('42 sessions'), findsOneWidget);
        expect(find.text('3.5 sessions per week'), findsOneWidget);
        expect(find.text('Fewer gaps than other periods'), findsOneWidget);
        expect(
          find.text('Consistency improved during this chapter.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Compare with last year'));
        await tester.tap(find.text('Compare with last year'));
        await tester.pumpAndSettle();

        // Screen 36 — Insufficient Evidence (fail-closed abstention)
        expect(find.text('Not enough evidence yet'), findsOneWidget);
        expect(
          find.text('Snapara will not guess from photos alone.'),
          findsOneWidget,
        );
        expect(find.text('Missing information'), findsOneWidget);
        expect(find.text('Comparable front photos'), findsOneWidget);
        expect(find.text('What would help'), findsOneWidget);

        await tester.ensureVisible(find.text('Capture guided photo'));
        await tester.tap(find.text('Capture guided photo'));
        await tester.pumpAndSettle();
        expect(find.text('Smart Capture Stub'), findsOneWidget);
      },
    );
  });
}
