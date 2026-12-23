import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/presentation/authentication_controller.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_age_account_creation_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_demo_archive_tour_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_splash_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_welcome_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 01 — Entry Screens (01–04)', () {
    testWidgets(
      'Splash -> Welcome -> Demo Archive Tour -> Age & Account Creation flow works end-to-end',
      (tester) async {
        final repo = _FakeAuthRepository();
        final auth = AuthenticationController(repo);
        addTearDown(() async {
          auth.dispose();
          await repo.close();
        });

        final router = GoRouter(
          initialLocation: SnaparaV2Routes.splash,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.splash,
              builder: (context, state) =>
                  const V2SplashScreen(showContinueAction: true),
            ),
            GoRoute(
              path: SnaparaV2Routes.welcome,
              builder: (context, state) => const V2WelcomeScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.demoTour,
              builder: (context, state) => const V2DemoArchiveTourScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.createAccount,
              builder: (context, state) =>
                  V2AgeAccountCreationScreen(controller: auth),
            ),
            GoRoute(
              path: '/sign-in',
              builder: (context, state) =>
                  const Scaffold(body: Text('Sign In Stub')),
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
        await tester.pump();

        // Screen 01 — Splash
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('SNAPARA'), findsOneWidget);
        expect(
          find.text('Your life. Your progress. Your story.'),
          findsOneWidget,
        );
        expect(
          find.text('Private by design. Personal by nature.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Begin'));
        await tester.pumpAndSettle();

        // Screen 02 — Welcome
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('SNAPARA'), findsOneWidget);
        expect(
          find.text('Your transformation,\nunderstood\nthrough time.'),
          findsOneWidget,
        );
        expect(find.text('Living Body Archive'), findsOneWidget);
        expect(find.text('Temporal Mirror'), findsOneWidget);
        expect(find.text('Transformation Films'), findsOneWidget);
        expect(find.text('Begin'), findsOneWidget);
        expect(find.text('I already have an account'), findsOneWidget);

        await tester.ensureVisible(find.text('Temporal Mirror'));
        await tester.tap(find.text('Temporal Mirror'));
        await tester.pumpAndSettle();

        // Screen 03 — Demo Archive Tour (isolated sample data + 4 compact rows)
        expect(find.text('DEMO ARCHIVE'), findsOneWidget);
        expect(find.text('Explore\nSnapara'), findsOneWidget);
        expect(
          find.text('Sample data only.\nNothing here is your archive.'),
          findsOneWidget,
        );
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Film'), findsOneWidget);
        expect(find.text('Exit demo'), findsOneWidget);

        await tester.ensureVisible(find.text('Intelligence'));
        await tester.tap(find.text('Intelligence'));
        await tester.pumpAndSettle();
        expect(find.text('Evidence answers'), findsOneWidget);

        await tester.tap(find.text('Start tour'));
        await tester.pumpAndSettle();

        // Screen 04 — Age & Account Creation (18+ fail-closed + register wiring)
        expect(find.text('Step 1 of 4'), findsOneWidget);
        expect(find.text('Create your\nprivate archive.'), findsOneWidget);
        expect(find.text('For adults 18 and older.'), findsOneWidget);
        expect(find.text('I confirm I am 18 or older.'), findsOneWidget);
        expect(find.text('Continue with Apple'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(
          find.textContaining('We send a password reset link'),
          findsOneWidget,
        );

        // Submitting without 18+ confirmation fails closed.
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('18 or older before continuing'),
          findsOneWidget,
        );
        expect(repo.registeredEmail, isNull);

        // Confirm 18+ and fill email/password -> delegates to AuthenticationController.register.
        await tester.ensureVisible(find.byType(Checkbox));
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'alex@example.com');
        await tester.enterText(fields.at(1), 'StrongPass123!');

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(repo.registeredEmail, 'alex@example.com');
      },
    );
  });
}

final class _FakeAuthRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? registeredEmail;

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  String? get currentEmail => registeredEmail;

  @override
  Future<bool> checkEmailVerification(String uid) async => false;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    registeredEmail = email;
  }

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> signOut() async {}
}
