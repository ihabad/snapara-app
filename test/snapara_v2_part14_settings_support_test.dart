import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_help_support_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_notifications_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_privacy_settings_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_shared_reports_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 14 — Settings, Sharing & Support (Screens 53–56)', () {
    testWidgets(
      'Screens 53–56 render, support revoke/notification/search controls, show non-punitive copy, and preserve 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.privacySettings,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.privacySettings,
              builder: (context, state) => const V2PrivacySettingsScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.sharedReports,
              builder: (context, state) => const V2SharedReportsScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.notifications,
              builder: (context, state) => const V2NotificationsScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.helpSupport,
              builder: (context, state) => const V2HelpSupportScreen(),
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

        // Screen 53 — Privacy and Settings + 5-tab shell
        expect(find.text('Privacy and Settings'), findsOneWidget);
        expect(find.text('Photos on this device'), findsOneWidget);
        expect(find.text('Export my archive'), findsOneWidget);
        expect(find.text('Delete account'), findsOneWidget);
        expect(
          find.text('You control what Snapara can access.'),
          findsOneWidget,
        );
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.tap(find.text('Shared reports'));
        await tester.pumpAndSettle();

        // Screen 54 — Shared Reports
        expect(find.text('You control every share.'), findsOneWidget);
        expect(find.text('Sleep Routine report'), findsOneWidget);
        expect(find.text('Consistency summary'), findsOneWidget);
        expect(
          find.text('Revoking stops future access immediately.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Revoke access'));
        await tester.pumpAndSettle();
        expect(find.text('Revoked'), findsOneWidget);

        await tester.ensureVisible(find.text('Share a report'));
        await tester.tap(find.text('Share a report'));
        await tester.pumpAndSettle();

        // Screen 55 — Notifications
        expect(find.text('Gentle reminders, never pressure.'), findsOneWidget);
        expect(find.text('Quiet hours'), findsOneWidget);
        expect(find.text('22:00'), findsOneWidget);
        expect(find.text('07:00'), findsOneWidget);
        expect(
          find.text('Missed captures are never failures.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Preview reminder'));
        await tester.tap(find.text('Preview reminder'));
        await tester.pumpAndSettle();

        // Screen 56 — Help and Support
        expect(find.text('Help and Support'), findsOneWidget);
        expect(find.text('Privacy and your photos'), findsOneWidget);
        expect(find.text('All systems normal'), findsOneWidget);
        expect(find.text('Contact support'), findsOneWidget);
        expect(find.text('About Snapara'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Proof');
        await tester.pumpAndSettle();
        expect(find.text('Captures and Proof Seal'), findsOneWidget);
        expect(find.text('Films and sharing'), findsNothing);
      },
    );
  });
}
