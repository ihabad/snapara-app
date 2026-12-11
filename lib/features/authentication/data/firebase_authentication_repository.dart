import 'package:firebase_auth/firebase_auth.dart';

import '../domain/account_boundary.dart';
import 'authentication_repository.dart';

final class FirebaseAuthenticationRepository
    implements AuthenticationRepository {
  FirebaseAuthenticationRepository(this._auth);

  final FirebaseAuth _auth;
  static const _allowedProviders = {'password', 'google.com', 'apple.com'};

  @override
  Stream<String?> get accountChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Future<bool> checkEmailVerification(String uid) async {
    await _requireCurrentUser(uid).reload();
    final user = _requireCurrentUser(uid);
    if (user.isAnonymous) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    if (!user.emailVerified) return false;
    final token = await user.getIdTokenResult(true);
    _requireCurrentUser(uid);
    if (!_allowedProviders.contains(token.signInProvider)) {
      throw const AuthFailure(AuthFailureReason.providerUnavailable);
    }
    return token.claims?['email_verified'] == true;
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
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    }
  }

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(AuthFailureReason.unavailable);
      }
      final trimmedName = displayName?.trim();
      if (trimmedName != null && trimmedName.isNotEmpty) {
        await user.updateDisplayName(trimmedName);
      }
      await _requireCurrentUser(user.uid).sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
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
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapError(error.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthFailure(_mapError(error.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static AuthFailureReason _mapError(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' ||
    'user-disabled' => AuthFailureReason.invalidCredentials,
    'email-already-in-use' => AuthFailureReason.emailInUse,
    'weak-password' => AuthFailureReason.weakPassword,
    'too-many-requests' => AuthFailureReason.tooManyRequests,
    'network-request-failed' => AuthFailureReason.network,
    _ => AuthFailureReason.unavailable,
  };
}
