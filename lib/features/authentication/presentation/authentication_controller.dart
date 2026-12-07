import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/authentication_repository.dart';

enum AuthenticationStage {
  checking,
  signedOut,
  unverified,
  verified,
  unavailable,
}

enum AuthenticationNotice { none, failed, verificationSent, passwordResetSent }

final class AuthenticationController extends ChangeNotifier {
  AuthenticationController(this._repository) {
    _subscription = _repository.accountChanges.listen(
      (uid) {
        _uid = uid;
        unawaited(_checkSession());
      },
      onError: (Object _) {
        _sessionCheck++;
        _stage = AuthenticationStage.unavailable;
        notifyListeners();
      },
    );
  }

  final AuthenticationRepository _repository;
  late final StreamSubscription<String?> _subscription;
  String? _uid;
  int _sessionCheck = 0;
  bool _disposed = false;
  bool _working = false;
  AuthenticationStage _stage = AuthenticationStage.checking;
  AuthenticationNotice _notice = AuthenticationNotice.none;

  AuthenticationStage get stage => _stage;
  AuthenticationNotice get notice => _notice;
  bool get working => _working;

  Future<void> _checkSession() async {
    final check = ++_sessionCheck;
    final uid = _uid;
    if (uid == null) {
      _stage = AuthenticationStage.signedOut;
      notifyListeners();
      return;
    }

    _stage = AuthenticationStage.checking;
    notifyListeners();
    AuthenticationStage result;
    try {
      final verified = await _repository.checkEmailVerification(uid);
      result = verified
          ? AuthenticationStage.verified
          : AuthenticationStage.unverified;
    } catch (_) {
      result = AuthenticationStage.unavailable;
    }
    if (check != _sessionCheck) return;
    _stage = result;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _perform(() => _repository.signIn(email, password));

  Future<void> register(String email, String password) =>
      _perform(() => _repository.register(email, password));

  Future<void> resendVerification() => _perform(
    _repository.sendVerification,
    success: AuthenticationNotice.verificationSent,
  );

  Future<void> resetPassword(String email) => _perform(
    () => _repository.sendPasswordReset(email),
    success: AuthenticationNotice.passwordResetSent,
  );

  Future<void> refresh() => _perform(_checkSession);

  Future<void> signOut() => _perform(() async {
    _sessionCheck++;
    _stage = AuthenticationStage.checking;
    notifyListeners();
    try {
      await _repository.signOut();
    } catch (_) {
      _stage = AuthenticationStage.unavailable;
      rethrow;
    }
  });

  Future<void> _perform(
    Future<void> Function() action, {
    AuthenticationNotice success = AuthenticationNotice.none,
  }) async {
    if (_working || _disposed) return;
    _working = true;
    _notice = AuthenticationNotice.none;
    notifyListeners();
    try {
      await action();
      _notice = success;
    } catch (_) {
      _notice = AuthenticationNotice.failed;
    } finally {
      _working = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionCheck++;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
