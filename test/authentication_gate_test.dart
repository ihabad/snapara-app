import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';

void main() {
  testWidgets(
    'deep links require fresh verification and sign-out closes the route',
    (tester) async {
      final repository = _FakeAuthenticationRepository();
      addTearDown(repository.close);
      await tester.pumpWidget(MyApp(authentication: repository));
      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
              as GoRouter;

      repository.account(null);
      router.go('/verified-preview');
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);

      repository.checks['first-user'] = () async => false;
      repository.account('first-user');
      await tester.pumpAndSettle();
      router.go('/verified-preview');
      await tester.pumpAndSettle();
      expect(find.text('Resend verification link'), findsOneWidget);

      repository.checks['first-user'] = () async => true;
      await tester.tap(find.text('Check verification'));
      await tester.pumpAndSettle();
      expect(
        find.text('Email verified in the Firebase emulator.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text('Email verified in the Firebase emulator.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a stale verification result cannot grant access to a new account',
    (tester) async {
      final repository = _FakeAuthenticationRepository();
      addTearDown(repository.close);
      final oldSession = Completer<bool>();
      repository.checks['old-user'] = () => oldSession.future;
      repository.checks['new-user'] = () async => false;

      await tester.pumpWidget(MyApp(authentication: repository));
      repository.account('old-user');
      await tester.pump();
      repository.account('new-user');
      await tester.pumpAndSettle();
      oldSession.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('Resend verification link'), findsOneWidget);
      expect(
        find.text('Email verified in the Firebase emulator.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'an unavailable verification service keeps the protected route closed',
    (tester) async {
      final repository = _FakeAuthenticationRepository();
      addTearDown(repository.close);
      repository.checks['cached-user'] = () async =>
          throw StateError('offline');

      await tester.pumpWidget(MyApp(authentication: repository));
      repository.account('cached-user');
      await tester.pumpAndSettle();

      expect(
        find.textContaining('The session could not be verified'),
        findsOneWidget,
      );
      expect(
        find.text('Email verified in the Firebase emulator.'),
        findsNothing,
      );
    },
  );
}

final class _FakeAuthenticationRepository implements AuthenticationRepository {
  final _accounts = StreamController<String?>();
  final checks = <String, Future<bool> Function()>{};

  void account(String? uid) => _accounts.add(uid);

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  Future<bool> checkEmailVerification(String uid) => checks[uid]!();

  @override
  Future<void> signIn(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<void> register(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<void> sendVerification() => throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<void> signOut() async => account(null);
}
