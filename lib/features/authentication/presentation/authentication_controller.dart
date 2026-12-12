import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/authentication_repository.dart';
import '../domain/account_boundary.dart';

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
        _uid = null;
        _stage = AuthenticationStage.unavailable;
        notifyListeners();
      },
    );
  }

  final AuthenticationRepository _repository;
  late final StreamSubscription<String?> _subscription;
  String? _uid;
  int _sessionCheck = 0;
  int _opGeneration = 0;
  bool _disposed = false;
  bool _working = false;
  AuthenticationStage _stage = AuthenticationStage.checking;
  AuthenticationNotice _notice = AuthenticationNotice.none;
  AuthFailureReason? _failureReason;

  AuthenticationStage get stage => _stage;
  AuthenticationNotice get notice => _notice;
  AuthFailureReason? get failureReason => _failureReason;
  bool get working => _working;
  String? get uid => _stage == AuthenticationStage.verified ? _uid : null;
  String? get cachedUid =>
      _stage == AuthenticationStage.verified ||
          _stage == AuthenticationStage.unavailable
      ? _uid
      : null;
  String? get email => _repository.currentEmail;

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
    if (_disposed || check != _sessionCheck) return;
    _stage = result;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _perform(() => _repository.signIn(email, password));

  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) => _perform(
    () => _repository.register(email, password, displayName: displayName),
  );

  Future<void> signInWithGoogle() => _perform(_repository.signInWithGoogle);

  Future<void> signInWithApple() => _perform(_repository.signInWithApple);

  Future<void> resendVerification() => _perform(
    _repository.sendVerification,
    success: AuthenticationNotice.verificationSent,
  );

  Future<void> resetPassword(String email) => _perform(
    () => _repository.sendPasswordReset(email),
    success: AuthenticationNotice.passwordResetSent,
  );

  Future<void> refresh() => _perform(_checkSession);

  Future<void> signOut() async {
    if (_disposed) return;
    final op = ++_opGeneration;
    _sessionCheck++;
    _uid = null;
    _working = true;
    _notice = AuthenticationNotice.none;
    _failureReason = null;
    _stage = AuthenticationStage.checking;
    notifyListeners();
    try {
      await _repository.signOut().timeout(const Duration(seconds: 15));
      if (_disposed || op != _opGeneration) return;
      _stage = AuthenticationStage.signedOut;
    } on AuthFailure catch (failure) {
      if (_disposed || op != _opGeneration) return;
      _stage = AuthenticationStage.unavailable;
      _notice = AuthenticationNotice.failed;
      _failureReason = failure.reason;
    } catch (_) {
      if (_disposed || op != _opGeneration) return;
      _stage = AuthenticationStage.unavailable;
      _notice = AuthenticationNotice.failed;
      _failureReason = AuthFailureReason.unavailable;
    } finally {
      if (!_disposed && op == _opGeneration) {
        _working = false;
        notifyListeners();
      }
    }
  }

  void clearNotice() {
    if (_notice == AuthenticationNotice.none && _failureReason == null) return;
    _notice = AuthenticationNotice.none;
    _failureReason = null;
    notifyListeners();
  }

  Future<void> _perform(
    Future<void> Function() action, {
    AuthenticationNotice success = AuthenticationNotice.none,
  }) async {
    if (_working || _disposed) return;
    final op = ++_opGeneration;
    _working = true;
    _notice = AuthenticationNotice.none;
    _failureReason = null;
    notifyListeners();
    try {
      await action();
      if (_disposed || op != _opGeneration) return;
      _notice = success;
    } on AuthFailure catch (failure) {
      if (_disposed || op != _opGeneration) return;
      _notice = AuthenticationNotice.failed;
      _failureReason = failure.reason;
    } catch (_) {
      if (_disposed || op != _opGeneration) return;
      _notice = AuthenticationNotice.failed;
      _failureReason = AuthFailureReason.unavailable;
    } finally {
      if (!_disposed && op == _opGeneration) {
        _working = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionCheck++;
    _opGeneration++;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
