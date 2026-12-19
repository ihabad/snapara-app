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

abstract interface class DisplayNameReadable {
  String? get currentDisplayName;
}

abstract interface class ReauthenticationCapable {
  Future<void> reauthenticateWithPassword(String password);
  Future<DateTime?> readLastAuthTimeUtc();
}

abstract interface class OtpVerificationCapable {
  Future<void> verifyEmailCode(String code);
  Future<void> verifyPasswordResetCode(String email, String code);
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });
}

/// Optional profile & security controls (Screen 59 — Account & Security).
/// Supports Email/Password, Google, and Apple only (never Facebook).
abstract interface class AccountProfileCapable {
  SignInMethod get connectedSignInMethod;

  Future<void> updateDisplayName(String name);

  Future<void> requestEmailChange(String newEmail);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
