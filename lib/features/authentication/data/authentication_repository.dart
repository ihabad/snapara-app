import '../domain/account_boundary.dart';

abstract interface class AuthenticationRepository {
  Stream<String?> get accountChanges;
  String? get currentEmail;

  Future<bool> checkEmailVerification(String uid);
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password, {String? displayName});
  Future<void> signInWithGoogle() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));
  Future<void> signInWithApple() =>
      Future.error(const AuthFailure(AuthFailureReason.providerUnavailable));
  Future<void> sendVerification();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

abstract interface class ReauthenticationCapable {
  Future<void> reauthenticateWithPassword(String password);
  Future<DateTime?> readLastAuthTimeUtc();
}
