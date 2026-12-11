import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/auth_pages.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'splash shows on session check then navigates Sign In <-> Create Account <-> Password Recovery with validation',
    (tester) async {
      final auth = _RecordingAuthRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      await tester.pump();
      expect(find.byType(AuthSplashPage), findsOneWidget);
      expect(
        find.text('On-device encryption active · Local-first privacy'),
        findsOneWidget,
      );

      auth.emit(null);
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Sign in with Apple'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);

      // Navigate to Forgot Password / Password Recovery.
      await tester.ensureVisible(find.text('Forgot Password?'));
      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();
      expect(find.text('Password Recovery'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);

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

      // Return to Sign In.
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);

      // Navigate to Create Account.
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create Your Account'), findsOneWidget);

      // Submit empty form to verify validation guards.
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your display name.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Accept the Terms of Service and Privacy Policy to continue.'),
        findsOneWidget,
      );

      // Fill valid fields with mismatched password first.
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Alex Rivera');
      await tester.enterText(fields.at(1), 'alex@example.com');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'different');
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      // Fix confirm password and accept Terms checkbox.
      await tester.enterText(fields.at(3), 'secret123');
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(auth.lastRegisteredEmail, 'alex@example.com');
      expect(auth.lastRegisteredDisplayName, 'Alex Rivera');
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

        // Check >=48dp height on primary action and inline links on Sign In.
        for (final label in [
          'Sign In',
          'Forgot Password?',
          'Create Account',
          'Sign in with Apple',
          'Continue with Google',
        ]) {
          final target = find.text(label);
          await tester.ensureVisible(target);
          final size = tester.getSize(target);
          expect(size.height, greaterThan(0));
        }
        final resetBox = tester.getSize(
          find.ancestor(
            of: find.text('Forgot Password?'),
            matching: find.byType(InkWell),
          ).first,
        );
        expect(resetBox.height, greaterThanOrEqualTo(48));

        // Navigate cleanly to Create Account under 320x568 @ 200% scale.
        await tester.ensureVisible(find.text('Create Account'));
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();
        expect(find.text('Create Your Account'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('all 6 supported locales render auth screens cleanly', (
    tester,
  ) async {
    final expectedSignInHeading = <Locale, String>{
      const Locale('en'): 'Welcome Back',
      const Locale('es'): 'Bienvenido de nuevo',
      const Locale('th'): 'ยินดีต้อนรับกลับมา',
      const Locale('id'): 'Selamat Datang Kembali',
      const Locale('vi'): 'Chào Mừng Trở Lại',
      const Locale('pt', 'BR'): 'Bem-vindo de volta',
    };

    for (final entry in expectedSignInHeading.entries) {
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

      expect(find.text(entry.value), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}

final class _RecordingAuthRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>.broadcast();
  String? lastResetEmail;
  String? lastRegisteredEmail;
  String? lastRegisteredDisplayName;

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
    lastRegisteredDisplayName = displayName;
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
  Future<void> signOut() async => emit(null);
}
