import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/main_emulator.dart' as emulator_app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'register, verify, sign out, sign in and reset in local Firebase',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [const Locale('en')];
      addTearDown(dispatcher.clearLocalesTestValue);
      await emulator_app.main();
      final auth = FirebaseAuth.instance;
      expect(auth.app.options.projectId, 'demo-snapara-phase2a');
      await auth.signOut();
      addTearDown(auth.signOut);

      final email = _testEmail();
      final password = _randomValue();
      final newPassword = _randomValue();
      final verified = find.text('Email verified in the Firebase emulator.');

      await _waitFor(tester, find.text('Sign in'));
      await _enterCredentials(tester, email, password);
      await _tap(tester, 'Create account');
      await _waitFor(tester, find.text('Resend verification link'));
      expect(verified, findsNothing);
      expect(auth.currentUser?.emailVerified, isFalse);
      final accountUid = auth.currentUser?.uid;
      expect(accountUid, isNotNull);

      // Ask explicitly so the verification code is present after registration.
      await _tap(tester, 'Resend verification link');
      await _waitFor(
        tester,
        find.text('Verification link requested from the local emulator.'),
      );
      final verificationCode = await _readCode(email, 'VERIFY_EMAIL');
      await auth.applyActionCode(verificationCode);
      await _tap(tester, 'Check verification');
      await _waitFor(tester, verified);

      await _tap(tester, 'Sign out');
      await _waitFor(tester, find.text('Sign in'));
      expect(auth.currentUser, isNull);

      await _enterCredentials(tester, email, password);
      await _tap(tester, 'Sign in');
      await _waitFor(tester, verified);
      expect(auth.currentUser?.uid, accountUid);

      await _tap(tester, 'Sign out');
      await _waitFor(tester, find.text('Sign in'));
      await _waitFor(tester, _enabledFields(), count: 2);
      await tester.enterText(_enabledFields().first, email);
      await _tap(tester, 'Reset password');
      await _waitFor(
        tester,
        find.text(
          'If the test account exists, a reset link is available in the local emulator.',
        ),
      );
      await auth.confirmPasswordReset(
        code: await _readCode(email, 'PASSWORD_RESET'),
        newPassword: newPassword,
      );

      await _enterCredentials(tester, email, password);
      await _tap(tester, 'Sign in');
      await _waitFor(
        tester,
        find.text('The request could not be completed. Try again.'),
      );
      expect(auth.currentUser, isNull);
      await _enterCredentials(tester, email, newPassword);
      await _tap(tester, 'Sign in');
      await _waitFor(tester, verified);
      expect(auth.currentUser?.uid, accountUid);

      await _tap(tester, 'Sign out');
      final secondEmail = _testEmail();
      await _enterCredentials(tester, secondEmail, _randomValue());
      await _tap(tester, 'Create account');
      await _waitFor(tester, find.text('Resend verification link'));
      expect(auth.currentUser?.uid, isNotNull);
      expect(auth.currentUser?.uid, isNot(accountUid));
      expect(auth.currentUser?.emailVerified, isFalse);
      expect(verified, findsNothing);
    },
  );
}

String _randomValue() {
  final random = Random.secure();
  return base64UrlEncode(List.generate(18, (_) => random.nextInt(256)));
}

String _testEmail() => 'android-${_randomValue().toLowerCase()}@example.test';

Future<void> _enterCredentials(
  WidgetTester tester,
  String email,
  String password,
) async {
  await _waitFor(tester, _enabledFields(), count: 2);
  await tester.enterText(_enabledFields().first, email);
  await tester.enterText(_enabledFields().last, password);
}

Finder _enabledFields() => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.enabled == true,
);

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate(
      (widget) => widget is ButtonStyleButton && widget.onPressed != null,
    ),
  );
  await _waitFor(tester, button);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  int count = 1,
}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (finder.evaluate().length == count) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsNWidgets(count));
}

Future<String> _readCode(String email, String requestType) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.http(
        '10.0.2.2:19099',
        '/emulator/v1/projects/demo-snapara-phase2a/oobCodes',
      ),
    );
    request.followRedirects = false;
    final response = await request.close();
    expect(response.statusCode, 200);
    final data = jsonDecode(
      await response.transform(utf8.decoder).join(),
    ) as Map<String, dynamic>;
    final records = (data['oobCodes'] as List)
        .whereType<Map<String, dynamic>>();
    final codes = records.where(
      (row) =>
          (row['email'] as String?)?.toLowerCase() == email.toLowerCase() &&
          row['requestType'] == requestType,
    );
    expect(codes, isNotEmpty, reason: 'Emulator should record $requestType.');
    return codes.last['oobCode'] as String;
  } finally {
    client.close(force: true);
  }
}
