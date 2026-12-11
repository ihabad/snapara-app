import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/auth_pages.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'splash shows On-device encrypted & Local-first privacy, then navigates Sign In <-> Create Account <-> Forgot Password with validation',
    (tester) async {
      final auth = _RecordingAuthRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      await tester.pump();
      expect(find.byType(AuthSplashPage), findsOneWidget);
      expect(find.text('On-device encrypted'), findsOneWidget);
      expect(find.text('Local-first privacy'), findsOneWidget);

      auth.emit(null);
      await tester.pumpAndSettle();

      // Sign In card elements + password visibility toggle.
      expect(find.text('Sign In'), findsNWidgets(2)); // card title + primary button
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot Password'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);

      // Navigate to Forgot Password.
      await tester.ensureVisible(find.text('Forgot Password'));
      await tester.tap(find.text('Forgot Password'));
      await tester.pumpAndSettle();
      expect(find.text('Forgot Password'), findsOneWidget);
      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);
      expect(find.text('Back to Sign In'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'alex@example.com');
      await tester.ensureVisible(find.text('Send Reset Link'));
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();
      expect(auth.lastResetEmail, 'alex@example.com');
      expect(
        find.text(
          'If an account exists under this email, a reset link has been sent.',
        ),
        findsOneWidget,
      );

      // Return to Sign In via underlined Back to Sign In link.
      await tester.ensureVisible(find.text('Back to Sign In'));
      await tester.tap(find.text('Back to Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Forgot Password'), findsOneWidget);

      // Navigate to Create Account.
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create Account'), findsNWidgets(2)); // header title + primary button
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Already have an account?'), findsOneWidget);

      // Submit empty form to verify validation guards.
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Enter a password.'), findsNWidgets(2));

      // Fill valid email with mismatched confirm password.
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'alex@example.com');
      await tester.enterText(fields.at(1), 'secret123');
      await tester.enterText(fields.at(2), 'different');
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      // Fix confirm password and submit.
      await tester.enterText(fields.at(2), 'secret123');
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();
      expect(auth.lastRegisteredEmail, 'alex@example.com');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'auth screens hold >=48dp touch targets and avoid overflow at 320x568 @ 200% text scale in Dark & Light themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final theme in [AppTheme.dark, AppTheme.light]) {
        final auth = _RecordingAuthRepository();
        addTearDown(auth.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: const AuthSplashPage(),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MyApp(
            key: ValueKey('scaled-${theme.brightness}'),
            authentication: auth,
          ),
        );
        auth.emit(null);
        await tester.pumpAndSettle();

        // Check >=48dp touch targets on Sign In button, Forgot Password, and Create Account links.
        for (final targetFinder in [
          find.text('Sign In').last,
          find.text('Forgot Password'),
          find.text('Create Account'),
        ]) {
          await tester.ensureVisible(targetFinder);
          final box = tester.getSize(
            find.ancestor(
              of: targetFinder,
              matching: find.byType(InkWell),
            ).first,
          );
          expect(box.height, greaterThanOrEqualTo(48));
        }

        // Navigate cleanly to Create Account under 320x568 @ 200% scale.
        await tester.ensureVisible(find.text('Create Account'));
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm Password'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Navigate back and into Forgot Password under 320x568 @ 200% scale.
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Forgot Password'));
        await tester.tap(find.text('Forgot Password'));
        await tester.pumpAndSettle();
        expect(find.text('Send Reset Link'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('all 6 supported locales render Splash & Auth strings cleanly', (
    tester,
  ) async {
    final expectedResetHeading = <Locale, String>{
      const Locale('en'): 'Sign In',
      const Locale('es'): 'Iniciar sesión',
      const Locale('th'): 'เข้าสู่ระบบ',
      const Locale('id'): 'Masuk',
      const Locale('vi'): 'Đăng Nhập',
      const Locale('pt', 'BR'): 'Entrar',
    };

    for (final entry in expectedResetHeading.entries) {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [entry.key];
      addTearDown(dispatcher.clearLocalesTestValue);

      final auth = _RecordingAuthRepository();
      addTearDown(auth.close);
      await tester.pumpWidget(
        MyApp(key: ValueKey(entry.key.toLanguageTag()), authentication: auth),
      );
      auth.emit(null);
      await tester.pumpAndSettle();

      expect(find.text(entry.value), findsWidgets);
      expect(tester.takeException(), isNull);
    }

    for (final locale in AppPreferences.supportedLocales) {
      final s = await AppLocalizations.delegate.load(locale);
      expect(s.authSplashLocalFirstCaption.isNotEmpty, isTrue);
      expect(s.authEmailShortPlaceholder.isNotEmpty, isTrue);
      expect(s.authForgotPasswordTitle.isNotEmpty, isTrue);
      expect(s.authBackToSignInLink.isNotEmpty, isTrue);
    }
  });
}

final class _RecordingAuthRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? lastResetEmail;
  String? lastRegisteredEmail;

  void emit(String? uid) => _accounts.add(uid);

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  String? get currentEmail => null;

  @override
  Future<bool> checkEmailVerification(String uid) async => true;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    lastRegisteredEmail = email;
  }

  @override
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {
    lastResetEmail = email;
  }

  @override
  Future<void> signOut() async {}
}
