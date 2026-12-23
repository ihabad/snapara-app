import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_manage_subscription_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_me_vault_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_profile_edit_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_subscription_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 13 — Profile & Subscription (Screens 49–52)', () {
    testWidgets(
      'Screens 49–52 render, show 18+ DOB notice, store-priced plans, exportability notice, and 5-tab shell',
      (tester) async {
        final router = GoRouter(
          initialLocation: SnaparaV2Routes.meVault,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.meVault,
              builder: (context, state) => const V2MeVaultScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.profileEdit,
              builder: (context, state) => const V2ProfileEditScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.subscription,
              builder: (context, state) => const V2SubscriptionScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.manageSubscription,
              builder: (context, state) => const V2ManageSubscriptionScreen(),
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

        // Screen 49 — Me and Personal Vault + 5-tab shell
        expect(find.text('Your archive'), findsOneWidget);
        expect(find.text('Personal Vault'), findsOneWidget);
        expect(find.text('Original photos'), findsOneWidget);
        expect(find.text('Proof Seals'), findsOneWidget);
        expect(find.text('Subscription'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsNWidgets(2));
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsNWidgets(2));

        await tester.tap(find.text('Your archive'));
        await tester.pumpAndSettle();

        // Screen 50 — Profile Edit
        expect(find.text('Profile'), findsOneWidget);
        expect(find.text('Date of birth'), findsOneWidget);
        expect(find.text('Used only to confirm 18 plus'), findsOneWidget);
        expect(find.text('Metric'), findsOneWidget);

        await tester.ensureVisible(find.text('Save changes'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();

        // Screen 51 — Subscription (store-priced, no hardcoded price)
        expect(find.text('Your story,\nwithout limits.'), findsOneWidget);
        expect(find.text('Annual'), findsOneWidget);
        expect(find.text('Monthly'), findsOneWidget);
        expect(find.text('Price shown before purchase'), findsNWidgets(2));
        expect(
          find.text('Cancel anytime in your store settings.'),
          findsOneWidget,
        );
        expect(find.text('Restore purchase'), findsOneWidget);
        expect(find.text('Continue free'), findsOneWidget);

        await tester.tap(find.text('Monthly'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Screen 52 — Manage Subscription
        expect(find.text('Current plan'), findsOneWidget);
        expect(find.text('Renews through your app store'), findsOneWidget);
        expect(find.text('Shown in store settings'), findsOneWidget);
        expect(find.text('Your archive remains exportable.'), findsOneWidget);
        expect(find.text('Manage in store'), findsOneWidget);
        expect(find.text('Continue free after expiry'), findsOneWidget);
      },
    );
  });
}
