import 'package:firebase_auth/firebase_auth.dart';

import 'authentication_repository.dart';

final class FirebaseAuthenticationRepository
    implements AuthenticationRepository {
  FirebaseAuthenticationRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<String?> get accountChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Future<bool> checkEmailVerification(String uid) async {
    await _requireCurrentUser(uid).reload();
    final user = _requireCurrentUser(uid);
    if (user.isAnonymous) {
      throw StateError('The local sign-in flow requires an email account.');
    }
    if (!user.emailVerified) return false;
    final token = await user.getIdTokenResult(true);
    _requireCurrentUser(uid);
    if (token.signInProvider != 'password') {
      throw StateError(
        'The local sign-in flow validates password credentials.',
      );
    }
    return token.claims?['email_verified'] == true;
  }

  User _requireCurrentUser(String uid) {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw StateError('The account changed before verification finished.');
    }
    return user;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> register(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('No user returned after registration.');
    await _requireCurrentUser(user.uid).sendEmailVerification();
  }

  @override
  Future<void> sendVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to request a verification link.');
    }
    await user.sendEmailVerification();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
