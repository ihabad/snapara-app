import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_delete_account_confirmation_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_export_delete_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_login_recovery_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_reset_password_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 15 — Data Control & Recovery (Screens 57–60)', () {
    testWidgets(
      'Screens 57–60 render, enforce fail-closed DELETE gate, show link-based recovery copy, and evaluate password rules',
      (tester) async {
        var deleteConfirmed = false;
        var resetConfirmed = false;

        final router = GoRouter(
          initialLocation: SnaparaV2Routes.exportDelete,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.exportDelete,
              builder: (context, state) => const V2ExportDeleteScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.deleteAccountConfirm,
              builder: (context, state) => V2DeleteAccountConfirmationScreen(
                onConfirmDelete: () {
                  deleteConfirmed = true;
                  context.go(SnaparaV2Routes.loginRecovery);
                },
              ),
            ),
            GoRoute(
              path: SnaparaV2Routes.loginRecovery,
              builder: (context, state) => const V2LoginRecoveryScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.resetPassword,
              builder: (context, state) => V2ResetPasswordScreen(
                onResetConfirmed: () {
                  resetConfirmed = true;
                  context.go(SnaparaV2Routes.loginRecovery);
                },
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

        // Screen 57 — Export and Delete
        expect(find.text('Your data'), findsOneWidget);
        expect(find.text('Prepare export'), findsOneWidget);
        expect(find.text('Delete account'), findsNWidgets(2));

        await tester.ensureVisible(find.text('Delete account').last);
        await tester.tap(find.text('Delete account').last);
        await tester.pumpAndSettle();

        // Screen 58 — Delete Account Confirmation (fail-closed DELETE gate)
        expect(find.text('Delete your account?'), findsOneWidget);
        expect(
          find.text('Subscription must be cancelled in store.'),
          findsOneWidget,
        );
        expect(find.text('Type DELETE to confirm'), findsOneWidget);

        // Disabled before typing DELETE
        await tester.tap(find.text('Delete permanently'));
        await tester.pumpAndSettle();
        expect(deleteConfirmed, isFalse);

        // Type exact DELETE -> enables and fires callback
        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete permanently'));
        await tester.pumpAndSettle();
        expect(deleteConfirmed, isTrue);

        // Screen 59 — Login and Recovery (link-based copy, no vendor names)
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(
          find.textContaining('We send a password reset link'),
          findsOneWidget,
        );
        expect(find.text('Continue with Apple'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);

        await tester.tap(find.text('Forgot password'));
        await tester.pumpAndSettle();

        // Screen 60 — Reset Password (real policy evaluation)
        expect(find.text('Create new\npassword'), findsOneWidget);
        expect(find.text('At least 10 characters'), findsOneWidget);
        expect(find.text('One number'), findsOneWidget);
        expect(find.text('One symbol'), findsOneWidget);
        expect(find.text('Passwords match'), findsOneWidget);

        // Weak password stays disabled
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'short');
        await tester.enterText(fields.at(1), 'short');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset password'));
        await tester.pumpAndSettle();
        expect(resetConfirmed, isFalse);

        // Valid 10+ char password with number + symbol + match -> succeeds
        await tester.enterText(fields.at(0), 'StrongPass1!');
        await tester.enterText(fields.at(1), 'StrongPass1!');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset password'));
        await tester.pumpAndSettle();
        expect(resetConfirmed, isTrue);
      },
    );
  });
}
