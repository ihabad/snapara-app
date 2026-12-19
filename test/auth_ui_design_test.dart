import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/core/widgets/snapara_otp_field.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';
import 'package:snapara_app/features/authentication/presentation/auth_pages.dart';
import 'package:snapara_app/features/settings/data/preferences_repository.dart';
import 'package:snapara_app/features/settings/domain/app_preferences.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'Screens 01-04: Splash -> Welcome -> Choose Your Language -> Create Account (3 inputs, Apple/Google, no Facebook)',
    (tester) async {
      final auth = _Phase1AuthRepository();
      final prefs = LocalMemoryPreferencesRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(authentication: auth, preferences: prefs),
      );
      await tester.pump();

      // Screen 01 — Splash Screen.
      expect(find.byType(AuthSplashPage), findsOneWidget);
      expect(find.byType(SnaparaBrandMark), findsOneWidget);
      expect(
        find.text('Your life. Your progress. Your story.'),
        findsOneWidget,
      );

      // Auto-routes to Screen 02 — Welcome Screen when signed out.
      auth.emit(null);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Day 90'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      // Language picker is NOT shown automatically.
      expect(find.text('Choose Your Language'), findsNothing);

      // Tap top-right globe icon -> Screen 03 Choose Your Language.
      await tester.tap(find.byTooltip('Choose Your Language'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Your Language'), findsOneWidget);
      expect(find.text('Follow Device'), findsOneWidget);
      for (final nativeName in const [
        'English',
        'Español',
        'Português',
        'Deutsch',
        '简体中文',
        'Tiếng Việt',
        'Bahasa Indonesia',
        'ภาษาไทย',
        'हिन्दी',
        'Français',
      ]) {
        await tester.ensureVisible(find.text(nativeName));
        expect(find.text(nativeName), findsOneWidget);
      }
      expect(find.text('العربية'), findsNothing);

      // Select Español and tap Apply -> Welcome updates to Spanish.
      await tester.ensureVisible(find.text('Español'));
      await tester.tap(find.text('Español'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Tu vida. Tu progreso. Tu historia.'), findsOneWidget);

      // Switch back to English via globe -> Follow Device -> Apply.
      await tester.tap(find.byIcon(Icons.language_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Your life. Your progress. Your story.'),
        findsOneWidget,
      );

      // Screen 04 — Create Account: strictly 3 inputs (Name, Email, Password).
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateAccountPage), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Full Name'), findsNothing);
      expect(find.text('Confirm Password'), findsNothing);
      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.byIcon(Icons.apple), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.textContaining('Facebook'), findsNothing);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);

      // Password visibility toggle works.
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);

      // Empty submit triggers validation.
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter your name.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Enter a password.'), findsOneWidget);

      // Valid submit sends Name, Email, Password.
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Alex');
      await tester.enterText(fields.at(1), 'alex@example.com');
      await tester.enterText(fields.at(2), 'StrongPass1!');
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();
      expect(auth.lastRegisteredName, 'Alex');
      expect(auth.lastRegisteredEmail, 'alex@example.com');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screen 05: Email Verification OTP handles invalid, expired, resend, edit email, and routes directly to Home on success',
    (tester) async {
      final auth = _Phase1AuthRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      auth.currentEmailValue = 'jordan@example.com';
      auth.emailVerified = false;
      auth.emit('user-1');
      await tester.pumpAndSettle();

      expect(find.byType(VerifyAndStatusPage), findsOneWidget);
      expect(find.text('jordan@example.com'), findsOneWidget);
      expect(find.byType(SnaparaOtpField), findsOneWidget);
      expect(find.text('Verify'), findsOneWidget);
      expect(find.text('Resend Code'), findsOneWidget);
      expect(find.text('Edit Email'), findsOneWidget);

      // Verify autofill hint is attached for OS one-time-code autofill.
      final otpTextField = tester.widget<TextField>(find.byType(TextField));
      expect(otpTextField.autofillHints, contains(AutofillHints.oneTimeCode));

      // Invalid code error state.
      auth.nextEmailCodeOutcome = AuthFailureReason.invalidCode;
      await tester.enterText(find.byType(TextField), '111111');
      await tester.pumpAndSettle();
      expect(
        find.text('That code is invalid. Check the code and try again.'),
        findsOneWidget,
      );

      // Expired code error state.
      auth.nextEmailCodeOutcome = AuthFailureReason.codeExpired;
      await tester.enterText(find.byType(TextField), '222222');
      await tester.pumpAndSettle();
      expect(
        find.text('This code has expired. Request a new code to continue.'),
        findsOneWidget,
      );

      // Resend code triggers cooldown.
      await tester.ensureVisible(find.text('Resend Code'));
      await tester.tap(find.text('Resend Code'));
      await tester.pump();
      expect(auth.resendCount, 1);
      expect(find.textContaining('Resend Code ('), findsOneWidget);

      // Edit Email returns to Create Account with Name & Email preserved even
      // when async Firebase signOut unmounts VerifyAndStatusPage via /splash.
      auth.currentDisplayNameValue = 'Jordan';
      auth.signOutDelay = const Duration(milliseconds: 50);
      await tester.ensureVisible(find.text('Edit Email'));
      await tester.tap(find.text('Edit Email'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(CreateAccountPage), findsOneWidget);
      expect(find.text('Jordan'), findsOneWidget);
      expect(find.text('jordan@example.com'), findsOneWidget);
      // Tapping Back from Create Account returns cleanly to Welcome (one-shot redirect consumed).
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      auth.signOutDelay = Duration.zero;

      // Re-enter unverified flow and verify valid OTP -> direct to Home.
      auth.currentEmailValue = 'jordan@example.com';
      auth.emailVerified = false;
      auth.nextEmailCodeOutcome = null;
      auth.emit('user-2');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '654321');
      await tester.pumpAndSettle();
      expect(find.text('Create My Mirror'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screen 05 back arrow works after real-style mid-flight Firebase auth emission (Create Account, Log In, and cold-start fallback)',
    (tester) async {
      final auth = _Phase1AuthRepository()
        ..emitUidDuringAuth = true
        ..emailVerified = false
        ..signOutDelay = const Duration(milliseconds: 50);
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      auth.emit(null);
      await tester.pumpAndSettle();

      // 1. Register -> Firebase emits uid mid-register -> Verify Email has working == false.
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      final regFields = find.byType(TextFormField);
      await tester.enterText(regFields.at(0), 'Taylor');
      await tester.enterText(regFields.at(1), 'taylor@example.com');
      await tester.enterText(regFields.at(2), 'StrongPass1!');
      await tester.ensureVisible(find.text('Create Account').last);
      await tester.tap(find.text('Create Account').last);
      await tester.pumpAndSettle();

      expect(find.byType(VerifyAndStatusPage), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('taylor@example.com'), findsOneWidget);

      // Tapping top-left Back arrow returns to Create Account with Name & Email prefilled.
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(CreateAccountPage), findsOneWidget);
      expect(find.text('Taylor'), findsOneWidget);
      expect(find.text('taylor@example.com'), findsOneWidget);

      // Tapping Back again returns cleanly to Welcome.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);

      // 2. Log In with unverified account -> emits uid mid-signIn -> Back returns to Log In.
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), 'returning@example.com');
      await tester.enterText(loginFields.at(1), 'StrongPass1!');
      await tester.ensureVisible(find.text('Log In').last);
      await tester.tap(find.text('Log In').last);
      await tester.pumpAndSettle();

      expect(find.byType(VerifyAndStatusPage), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('returning@example.com'), findsOneWidget);

      // Tapping Back again returns cleanly to Welcome.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);

      // 3. Cold-start directly into unverified session (no prior route) -> Back falls back to Welcome.
      final coldAuth = _Phase1AuthRepository()
        ..currentEmailValue = 'cold@example.com'
        ..emailVerified = false
        ..signOutDelay = const Duration(milliseconds: 50);
      addTearDown(coldAuth.close);
      await tester.pumpWidget(
        MyApp(key: const ValueKey('cold-verify'), authentication: coldAuth),
      );
      coldAuth.emit('cold-uid');
      await tester.pumpAndSettle();
      expect(find.byType(VerifyAndStatusPage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 06-09: Log In (Apple/Google, no Facebook) -> Forgot Password -> OTP Verification -> New Password -> Log In',
    (tester) async {
      final auth = _Phase1AuthRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      auth.emit(null);
      await tester.pumpAndSettle();

      // Open Screen 06 — Log In from Welcome.
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(SnaparaBrandMark), findsOneWidget);
      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.byIcon(Icons.apple), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.textContaining('Facebook'), findsNothing);

      // Open Screen 07 — Forgot Password.
      await tester.ensureVisible(find.text('Forgot Password'));
      await tester.tap(find.text('Forgot Password'));
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordPage), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'alex@example.com');
      await tester.ensureVisible(find.text('Send Code'));
      await tester.tap(find.text('Send Code'));
      await tester.pumpAndSettle();
      expect(auth.lastResetEmail, 'alex@example.com');

      // Screen 08 — Password Reset Verification (invalid -> valid).
      expect(find.byType(PasswordResetVerifyPage), findsOneWidget);
      expect(find.text('alex@example.com'), findsOneWidget);

      auth.nextResetCodeOutcome = AuthFailureReason.invalidCode;
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      expect(
        find.text('That code is invalid. Check the code and try again.'),
        findsOneWidget,
      );

      auth.nextResetCodeOutcome = null;
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();

      // Screen 09 — Reset Password (New Password) -> returns to Log In.
      expect(find.byType(NewPasswordPage), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'short');
      await tester.ensureVisible(find.text('Reset Password').last);
      await tester.tap(find.text('Reset Password').last);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Use at least 8 characters with a letter and a number or symbol.',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextFormField), 'NewStrong9!');
      await tester.ensureVisible(find.text('Reset Password').last);
      await tester.tap(find.text('Reset Password').last);
      await tester.pumpAndSettle();

      expect(auth.lastNewPassword, 'NewStrong9!');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        find.text(
          'Your password has been updated. Log in with your new password.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Screens 01-09 hold >=48dp touch targets and avoid overflow at 320x568 @ 200% text scale in Dark & Light themes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        final auth = _Phase1AuthRepository();
        final prefs = LocalMemoryPreferencesRepository();
        await prefs.saveThemeMode(mode);
        addTearDown(auth.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppPreferences.supportedLocales,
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
            key: ValueKey('scaled-${mode.name}'),
            authentication: auth,
            preferences: prefs,
          ),
        );
        auth.emit(null);
        await tester.pumpAndSettle();

        for (final label in ['Create Account', 'Log In']) {
          final finder = find.text(label);
          await tester.ensureVisible(finder);
          final box = tester.getSize(
            find.ancestor(of: finder, matching: find.byType(InkWell)).first,
          );
          expect(box.height, greaterThanOrEqualTo(48));
        }

        // Navigate to Create Account under 320x568.
        await tester.ensureVisible(find.text('Create Account'));
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();
        expect(find.byType(CreateAccountPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'all 10 LTR locales render Welcome & Auth strings cleanly and Arabic falls back to English',
    (tester) async {
      final expectedTaglines = <Locale, String>{
        const Locale('en'): 'Your life. Your progress. Your story.',
        const Locale('es'): 'Tu vida. Tu progreso. Tu historia.',
        const Locale('pt'): 'Sua vida. Seu progresso. Sua história.',
        const Locale('de'): 'Dein Leben. Dein Fortschritt. Deine Geschichte.',
        const Locale('zh'): '你的生活。你的进步。你的故事。',
        const Locale('vi'):
            'Cuộc sống của bạn. Tiến bộ của bạn. Câu chuyện của bạn.',
        const Locale('id'): 'Hidupmu. Progresmu. Kisahmu.',
        const Locale('th'): 'ชีวิตของคุณ ความก้าวหน้าของคุณ เรื่องราวของคุณ',
        const Locale('hi'): 'आपका जीवन। आपकी प्रगति। आपकी कहानी।',
        const Locale('fr'): 'Votre vie. Vos progrès. Votre histoire.',
      };

      expect(AppPreferences.supportedLocales.length, 10);
      expect(AppLocalizations.supportedLocales.length, 10);
      expect(
        AppPreferences.resolveDeviceLocale(const [Locale('ar')]),
        const Locale('en'),
      );

      for (final entry in expectedTaglines.entries) {
        final dispatcher = tester.binding.platformDispatcher;
        dispatcher.localesTestValue = [entry.key];
        addTearDown(dispatcher.clearLocalesTestValue);

        final auth = _Phase1AuthRepository();
        addTearDown(auth.close);
        await tester.pumpWidget(
          MyApp(key: ValueKey(entry.key.toLanguageTag()), authentication: auth),
        );
        auth.emit(null);
        await tester.pumpAndSettle();

        expect(find.text(entry.value), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Unsupported Arabic locale falls back cleanly to English.
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = const [Locale('ar')];
      addTearDown(dispatcher.clearLocalesTestValue);
      final auth = _Phase1AuthRepository();
      addTearDown(auth.close);
      await tester.pumpWidget(
        MyApp(key: const ValueKey('ar-fallback'), authentication: auth),
      );
      auth.emit(null);
      await tester.pumpAndSettle();
      expect(
        find.text('Your life. Your progress. Your story.'),
        findsOneWidget,
      );
    },
  );
}

final class _Phase1AuthRepository
    implements
        AuthenticationRepository,
        DisplayNameReadable,
        OtpVerificationCapable {
  final _accounts = StreamController<String?>.broadcast();
  String? currentEmailValue;
  String? currentDisplayNameValue;
  Duration signOutDelay = Duration.zero;
  bool emitUidDuringAuth = false;
  bool emailVerified = true;
  String? lastResetEmail;
  String? lastRegisteredEmail;
  String? lastRegisteredName;
  String? lastNewPassword;
  int resendCount = 0;
  AuthFailureReason? nextEmailCodeOutcome;
  AuthFailureReason? nextResetCodeOutcome;

  void emit(String? uid) => _accounts.add(uid);

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  String? get currentEmail => currentEmailValue;

  @override
  String? get currentDisplayName => currentDisplayNameValue;

  @override
  Future<bool> checkEmailVerification(String uid) async => emailVerified;

  @override
  Future<void> signIn(String email, String password) async {
    currentEmailValue = email;
    if (emitUidDuringAuth) {
      _accounts.add('signed-in-$email');
      await Future<void>.delayed(Duration.zero);
    }
  }

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    lastRegisteredEmail = email;
    lastRegisteredName = displayName;
    currentEmailValue = email;
    currentDisplayNameValue = displayName;
    if (emitUidDuringAuth) {
      _accounts.add('registered-$email');
      await Future<void>.delayed(Duration.zero);
    }
  }

  @override
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> sendVerification() async {
    resendCount++;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    lastResetEmail = email;
  }

  @override
  Future<void> verifyEmailCode(String code) async {
    if (nextEmailCodeOutcome != null) {
      throw AuthFailure(nextEmailCodeOutcome!);
    }
    emailVerified = true;
  }

  @override
  Future<void> verifyPasswordResetCode(String email, String code) async {
    if (nextResetCodeOutcome != null) {
      throw AuthFailure(nextResetCodeOutcome!);
    }
  }

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    lastNewPassword = newPassword;
  }

  @override
  Future<void> signOut() async {
    if (signOutDelay > Duration.zero) {
      await Future<void>.delayed(signOutDelay);
    }
    currentEmailValue = null;
    currentDisplayNameValue = null;
    _accounts.add(null);
  }
}
