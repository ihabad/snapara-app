abstract interface class AuthenticationRepository {
  Stream<String?> get accountChanges;

  Future<bool> checkEmailVerification(String uid);
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> sendVerification();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}
