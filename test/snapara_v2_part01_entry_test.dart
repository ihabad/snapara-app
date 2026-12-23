import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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
        expect(find.text('Snapara'), findsOneWidget);
        expect(
          find.text('Preparing local-first encrypted vault…'),
          findsOneWidget,
        );
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();

        // Screen 02 — Welcome (shows confirmed 5-tab shell labels)
        expect(find.text('On-device encrypted vault'), findsOneWidget);
        expect(find.text('Mirror'), findsOneWidget);
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.tap(find.text('Explore Demo Archive Tour'));
        await tester.pumpAndSettle();

        // Screen 03 — Demo Archive Tour (isolated demo badge + interactive 5-tab chips)
        expect(find.text('Demo Archive Tour'), findsOneWidget);
        expect(find.text('Isolated Demo'), findsOneWidget);
        expect(
          find.textContaining('Demo mode is completely isolated'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Intelligence'));
        await tester.tap(find.text('Intelligence'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Private on-device trends across habits'),
          findsOneWidget,
        );

        await tester.tap(find.text('Continue to Age & Account Creation'));
        await tester.pumpAndSettle();

        // Screen 04 — Age & Account Creation (age-gate validation + register wiring)
        expect(find.text('Age & Account Creation'), findsOneWidget);
        expect(find.textContaining('We send a password reset link'), findsOneWidget);

        // Submitting without age confirmation fails closed.
        await tester.tap(find.text('Create Private Account'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('meet the minimum age requirement'),
          findsOneWidget,
        );
        expect(repo.registeredEmail, isNull);

        // Fill form + confirm age -> delegates to AuthenticationController.register.
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Alex');
        await tester.enterText(fields.at(1), 'alex@example.com');
        await tester.enterText(fields.at(2), 'StrongPass123!');
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Create Private Account'));
        await tester.pumpAndSettle();
        expect(repo.registeredEmail, 'alex@example.com');
        expect(repo.registeredDisplayName, 'Alex');
      },
    );
  });
}

final class _FakeAuthRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? registeredEmail;
  String? registeredDisplayName;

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
    registeredDisplayName = displayName;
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
