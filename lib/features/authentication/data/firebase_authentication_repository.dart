import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../domain/account_boundary.dart';
import 'authentication_repository.dart';

final class FirebaseAuthenticationRepository
    implements
        AuthenticationRepository,
        DisplayNameReadable,
        ReauthenticationCapable,
        OtpVerificationCapable,
        AccountProfileCapable {
  FirebaseAuthenticationRepository(this._auth);

  final FirebaseAuth _auth;
  static const _allowedProviders = {'password', 'google.com', 'apple.com'};
  static const _requestTimeout = Duration(seconds: 20);

  @override
  Stream<String?> get accountChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  String? get currentDisplayName => _auth.currentUser?.displayName;

  @override
  Future<bool> checkEmailVerification(String uid) async {
    try {
      await _requireCurrentUser(uid).reload().timeout(_requestTimeout);
      final user = _requireCurrentUser(uid);
      if (user.isAnonymous) {
        throw const AuthFailure(AuthFailureReason.invalidCredentials);
      }
      if (!user.emailVerified) return false;
      final token = await user.getIdTokenResult(true).timeout(_requestTimeout);
      _requireCurrentUser(uid);
      if (!_allowedProviders.contains(token.signInProvider)) {
        throw const AuthFailure(AuthFailureReason.providerUnavailable);
      }
      return token.claims?['email_verified'] == true;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found' ||
          error.code == 'user-disabled' ||
          error.code == 'user-token-expired') {
        try {
          await _auth.signOut();
        } catch (_) {}
        throw const AuthFailure(AuthFailureReason.sessionInvalidated);
      }
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  User _requireCurrentUser(String uid) {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
    return user;
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    try {
      final credential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password)
          .timeout(_requestTimeout);
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(AuthFailureReason.unavailable);
      }
      final trimmedName = displayName?.trim();
      if (trimmedName != null && trimmedName.isNotEmpty) {
        await user.updateDisplayName(trimmedName).timeout(_requestTimeout);
      }
      await _requireCurrentUser(
        user.uid,
      ).sendEmailVerification().timeout(_requestTimeout);
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found' ||
          error.code == 'user-disabled' ||
          error.code == 'user-token-expired') {
        try {
          await _auth.signOut();
        } catch (_) {}
        throw const AuthFailure(AuthFailureReason.sessionInvalidated);
      }
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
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
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    final uid = user.uid;
    try {
      await user.sendEmailVerification().timeout(_requestTimeout);
      _requireCurrentUser(uid);
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found' ||
          error.code == 'user-disabled' ||
          error.code == 'user-token-expired') {
        try {
          await _auth.signOut();
        } catch (_) {}
        throw const AuthFailure(AuthFailureReason.sessionInvalidated);
      }
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  static const String _passwordResetContinueUrl = String.fromEnvironment(
    'SNAPARA_PASSWORD_RESET_URL',
  );

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      final continueUrl = _passwordResetContinueUrl.trim();
      final actionCodeSettings = continueUrl.isNotEmpty
          ? ActionCodeSettings(url: continueUrl)
          : null;
      await _auth
          .sendPasswordResetEmail(
            email: email,
            actionCodeSettings: actionCodeSettings,
          )
          .timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> reauthenticateWithPassword(String password) async {
    try {
      final user = _auth.currentUser;
      final email = user?.email?.trim();
      if (user == null || email == null || email.isEmpty || password.isEmpty) {
        throw const AuthFailure(AuthFailureReason.invalidCredentials);
      }
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential).timeout(_requestTimeout);
      await user.getIdToken(true).timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<DateTime?> readLastAuthTimeUtc() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      final tokenResult = await user
          .getIdTokenResult()
          .timeout(_requestTimeout);
      return tokenResult.authTime?.toUtc();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> verifyEmailCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      throw const AuthFailure(AuthFailureReason.invalidCode);
    }
    try {
      await _auth.applyActionCode(trimmed).timeout(_requestTimeout);
      await _auth.currentUser?.reload().timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> verifyPasswordResetCode(String email, String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      throw const AuthFailure(AuthFailureReason.invalidCode);
    }
    try {
      await _auth.verifyPasswordResetCode(trimmed).timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      throw const AuthFailure(AuthFailureReason.invalidCode);
    }
    try {
      await _auth
          .confirmPasswordReset(code: trimmed, newPassword: newPassword)
          .timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  SignInMethod get connectedSignInMethod {
    final providers =
        _auth.currentUser?.providerData.map((p) => p.providerId).toSet() ??
        const <String>{};
    if (providers.contains('apple.com')) return SignInMethod.apple;
    if (providers.contains('google.com')) return SignInMethod.google;
    return SignInMethod.emailPassword;
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    try {
      await user.updateDisplayName(name.trim()).timeout(_requestTimeout);
      await user.reload().timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    try {
      await user
          .verifyBeforeUpdateEmail(newEmail.trim())
          .timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await reauthenticateWithPassword(currentPassword);
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    try {
      await user.updatePassword(newPassword).timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut().timeout(_requestTimeout);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PlatformException {
      throw const AuthFailure(AuthFailureReason.unavailable);
    }
  }

  static AuthFailureReason _mapError(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' ||
    'user-disabled' => AuthFailureReason.invalidCredentials,
    'email-already-in-use' => AuthFailureReason.emailInUse,
    'weak-password' => AuthFailureReason.weakPassword,
    'invalid-action-code' => AuthFailureReason.invalidCode,
    'expired-action-code' => AuthFailureReason.codeExpired,
    'too-many-requests' => AuthFailureReason.tooManyRequests,
    'user-token-expired' => AuthFailureReason.sessionInvalidated,
    'network-request-failed' => AuthFailureReason.network,
    _ => AuthFailureReason.unavailable,
  };
}
