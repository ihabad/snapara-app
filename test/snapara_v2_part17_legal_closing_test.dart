import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_about_legal_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_closing_architecture_panel.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_privacy_policy_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_terms_of_service_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

Widget _wrapRouter(String initialLocation) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: SnaparaV2Routes.aboutLegal,
        builder: (context, state) => const V2AboutLegalScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.privacyPolicy,
        builder: (context, state) => const V2PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.termsOfService,
        builder: (context, state) => const V2TermsOfServiceScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.closingArchitecture,
        builder: (context, state) => const V2ClosingArchitecturePanel(),
      ),
      GoRoute(
        path: SnaparaV2Routes.helpSupport,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('HelpSupportTarget'))),
      ),
    ],
  );

  return MaterialApp.router(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  testWidgets(
    'Part 17 Screens 65–67 and Closing Panel render legal disclosures, 18+ positioning, and 5-tab architecture',
    (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Screen 65 — About and Legal
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.aboutLegal));
      await tester.pumpAndSettle();

      expect(find.text('About and Legal'), findsOneWidget);
      expect(find.text('Shown in store listing'), findsOneWidget);
      expect(find.text('Health and Fitness'), findsOneWidget);
      expect(find.text('Adults 18+'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Health data notice'), findsOneWidget);
      expect(find.text('Open source licenses'), findsOneWidget);
      expect(find.text('Acknowledgements'), findsOneWidget);
      expect(
        find.text('Snapara is not a medical diagnosis service.'),
        findsOneWidget,
      );

      // 5-tab shell present
      expect(find.text('Mirror'), findsOneWidget);
      expect(find.text('Capture'), findsOneWidget);
      expect(find.text('Chapters'), findsOneWidget);
      expect(find.text('Intelligence'), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);

      // Screen 66 — Privacy Policy
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.privacyPolicy));
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Private by design'), findsOneWidget);
      expect(
        find.text('Nothing is shared or published automatically.'),
        findsOneWidget,
      );
      expect(find.text('Photos and archive'), findsOneWidget);
      expect(find.text('Health and fitness data'), findsOneWidget);
      expect(find.text('Sharing and professionals'), findsOneWidget);
      expect(find.text('Retention and deletion'), findsOneWidget);
      expect(find.text('Your controls'), findsOneWidget);
      expect(
        find.text('Full policy version is shown in your account records.'),
        findsOneWidget,
      );
      expect(find.text('Download policy'), findsOneWidget);

      // Screen 67 — Terms of Service
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.termsOfService));
      await tester.pumpAndSettle();

      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Adults 18 plus'), findsOneWidget);
      expect(
        find.text(
          'Snapara is a health and fitness evidence archive, not a medical diagnosis service.',
        ),
        findsOneWidget,
      );
      expect(find.text('Your account and archive'), findsOneWidget);
      expect(find.text('Subscriptions and billing'), findsOneWidget);
      expect(find.text('Acceptable use'), findsOneWidget);
      expect(find.text('Health disclaimer'), findsOneWidget);
      expect(find.text('Ending your account'), findsOneWidget);
      expect(
        find.text('Full terms version is shown in your account records.'),
        findsOneWidget,
      );
      expect(find.text('Download terms'), findsOneWidget);

      // Closing Panel — Navigation Architecture
      await tester.pumpWidget(_wrapRouter(SnaparaV2Routes.closingArchitecture));
      await tester.pumpAndSettle();

      expect(find.text('SNAPARA 2.0'), findsOneWidget);
      expect(find.text('Navigation architecture'), findsOneWidget);
      expect(find.text('Mirror'), findsOneWidget);
      expect(find.text('See change through time'), findsOneWidget);
      expect(find.text('Capture'), findsOneWidget);
      expect(find.text('Guided proof capture'), findsOneWidget);
      expect(find.text('Chapters'), findsOneWidget);
      expect(find.text('Questions with evidence'), findsOneWidget);
      expect(find.text('Intelligence'), findsOneWidget);
      expect(find.text('Answers with limits'), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);
      expect(find.text('Vault, privacy and control'), findsOneWidget);
      expect(find.text('Your life. Your progress.'), findsOneWidget);
      expect(find.text('Your story.'), findsOneWidget);

      // Protected routes are NOT in publicEntryRoutes
      expect(
        SnaparaV2Routes.publicEntryRoutes.contains(SnaparaV2Routes.aboutLegal),
        isFalse,
      );
      expect(
        SnaparaV2Routes.publicEntryRoutes.contains(
          SnaparaV2Routes.closingArchitecture,
        ),
        isFalse,
      );
    },
  );
}
