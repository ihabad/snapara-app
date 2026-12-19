import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/authentication/domain/account_boundary.dart';

void main() {
  testWidgets(
    'production deep links fail closed until verified and active, and sign-out closes routes',
    (tester) async {
      final auth = _FakeAuthenticationRepository();
      final boundary = _FakeAccountBoundaryRepository();
      addTearDown(auth.close);

      await tester.pumpWidget(
        MyApp(authentication: auth, accountBoundary: boundary),
      );
      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig
              as GoRouter;

      auth.account(null);
      await tester.pumpAndSettle();
      for (final protected in [
        '/home',
        '/mirror',
        '/capture',
        '/reports',
        '/journey',
        '/profile',
      ]) {
        router.go(protected);
        await tester.pumpAndSettle();
        expect(
          find.text('Your life. Your progress. Your story.'),
          findsOneWidget,
        );
      }

      auth.checks['first-user'] = () async => false;
      auth.account('first-user');
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.text('Resend Code'), findsOneWidget);
      expect(find.text('Create My Mirror'), findsNothing);

      auth.checks['first-user'] = () async => true;
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      expect(find.text('Create My Mirror'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      // Screen 78 — confirm Sign Out dialog (preserves local vault photos/videos).
      expect(find.text('Sign out of Snapara?'), findsOneWidget);
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(find.text('Your life. Your progress. Your story.'), findsOneWidget);
      expect(find.text('Create My Mirror'), findsNothing);
    },
  );

  testWidgets(
    'suspended, deletion-pending, and unavailable account boundaries block product routes',
    (tester) async {
      final auth = _FakeAuthenticationRepository();
      final boundary = _FakeAccountBoundaryRepository();
      addTearDown(auth.close);

      auth.checks['user-1'] = () async => true;
      for (final status in [
        AccountStatus.suspended,
        AccountStatus.deletionPending,
        AccountStatus.unprovisioned,
      ]) {
        boundary.next = (uid) async => status == AccountStatus.unprovisioned
            ? null
            : AccountSummary(
                uid: uid,
                status: status,
                plan: PlanTier.pro,
                remoteVerified: true,
              );
        await tester.pumpWidget(
          MyApp(
            key: ValueKey(status),
            authentication: auth,
            accountBoundary: boundary,
          ),
        );
        auth.account('user-1');
        await tester.pumpAndSettle();
        expect(find.text('Account access restricted'), findsOneWidget);
        expect(find.text('Create My Mirror'), findsNothing);
      }

      boundary.next = (_) async => throw StateError('network');
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('unavailable'),
          authentication: auth,
          accountBoundary: boundary,
        ),
      );
      auth.account('user-1');
      await tester.pumpAndSettle();
      expect(find.text('Account access restricted'), findsOneWidget);
      expect(find.text('Create My Mirror'), findsNothing);
    },
  );

  testWidgets(
    'stale auth and account boundary completions cannot grant access after switch',
    (tester) async {
      final auth = _FakeAuthenticationRepository();
      final boundary = _FakeAccountBoundaryRepository();
      addTearDown(auth.close);

      final oldAuthCheck = Completer<bool>();
      auth.checks['old-user'] = () => oldAuthCheck.future;
      auth.checks['new-user'] = () async => false;

      await tester.pumpWidget(
        MyApp(authentication: auth, accountBoundary: boundary),
      );
      auth.account('old-user');
      await tester.pump();
      auth.account('new-user');
      await tester.pumpAndSettle();
      oldAuthCheck.complete(true);
      await tester.pumpAndSettle();

      expect(find.text('Resend Code'), findsOneWidget);
      expect(find.text('Create My Mirror'), findsNothing);
    },
  );

  testWidgets('emulatorPreview mode preserves local emulator verification gate', (
    tester,
  ) async {
    final auth = _FakeAuthenticationRepository();
    addTearDown(auth.close);
    await tester.pumpWidget(MyApp(authentication: auth, emulatorPreview: true));
    auth.checks['emu-1'] = () async => true;
    auth.account('emu-1');
    await tester.pumpAndSettle();
    expect(
      find.text('Email verified in the Firebase emulator.'),
      findsOneWidget,
    );
  });
}

final class _FakeAuthenticationRepository
    implements AuthenticationRepository, OtpVerificationCapable {
  final _accounts = StreamController<String?>.broadcast();
  final checks = <String, Future<bool> Function()>{};

  @override
  String? currentEmail;

  void account(String? uid) {
    currentEmail = uid == null ? null : '$uid@example.com';
    _accounts.add(uid);
  }

  Future<void> close() => _accounts.close();

  @override
  Stream<String?> get accountChanges => _accounts.stream;

  @override
  Future<bool> checkEmailVerification(String uid) => checks[uid]!();

  @override
  Future<void> signIn(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) => throw UnimplementedError();

  @override
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));

  @override
  Future<void> sendVerification() => throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<void> verifyEmailCode(String code) async {}

  @override
  Future<void> verifyPasswordResetCode(String email, String code) async {}

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<void> signOut() async => account(null);
}

final class _FakeAccountBoundaryRepository
    implements AccountBoundaryRepository {
  Future<AccountSummary?> Function(String uid)? next;

  @override
  Future<AccountSummary?> fetchAccount(String uid) {
    if (next != null) return next!(uid);
    return Future.value(
      AccountSummary(
        uid: uid,
        status: AccountStatus.active,
        plan: PlanTier.free,
        remoteVerified: true,
      ),
    );
  }
}
