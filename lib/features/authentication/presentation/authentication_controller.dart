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
  AuthenticationController(
    this._repository, {
    this.verificationResendCooldown = const Duration(seconds: 60),
  }) {
    _subscription = _repository.accountChanges.listen(
      (uid) {
        final previousUid = _uid;
        _uid = uid;
        if (previousUid != uid) {
          _opGeneration++;
          _cancelResendCooldown();
          _notice = AuthenticationNotice.none;
          _failureReason = null;
        }
        unawaited(_checkSession());
      },
      onError: (Object _) {
        _sessionCheck++;
        _opGeneration++;
        _cancelResendCooldown();
        _uid = null;
        _stage = AuthenticationStage.unavailable;
        notifyListeners();
      },
    );
  }

  final AuthenticationRepository _repository;
  final Duration verificationResendCooldown;
  late final StreamSubscription<String?> _subscription;
  String? _uid;
  int _sessionCheck = 0;
  int _opGeneration = 0;
  bool _disposed = false;
  bool _working = false;
  int _resendCooldownSecondsRemaining = 0;
  Timer? _resendCooldownTimer;
  AuthenticationStage _stage = AuthenticationStage.checking;
  AuthenticationNotice _notice = AuthenticationNotice.none;
  AuthFailureReason? _failureReason;

  AuthenticationStage get stage => _stage;
  AuthenticationNotice get notice => _notice;
  AuthFailureReason? get failureReason => _failureReason;
  bool get working => _working;
  int get resendCooldownSecondsRemaining => _resendCooldownSecondsRemaining;
  bool get canResendVerification =>
      !_working && !_disposed && _resendCooldownSecondsRemaining == 0;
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
    try {
      final verified = await _repository.checkEmailVerification(uid);
      if (_disposed || check != _sessionCheck) return;
      _stage = verified
          ? AuthenticationStage.verified
          : AuthenticationStage.unverified;
    } on AuthFailure catch (failure) {
      if (_disposed || check != _sessionCheck) return;
      if (failure.reason == AuthFailureReason.sessionInvalidated ||
          failure.reason == AuthFailureReason.invalidCredentials) {
        _uid = null;
        _cancelResendCooldown();
        _notice = AuthenticationNotice.failed;
        _failureReason = failure.reason;
        _stage = AuthenticationStage.signedOut;
      } else {
        _stage = AuthenticationStage.unavailable;
      }
    } catch (_) {
      if (_disposed || check != _sessionCheck) return;
      _stage = AuthenticationStage.unavailable;
    }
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

  Future<void> resendVerification() async {
    if (_working || _disposed || _resendCooldownSecondsRemaining > 0) return;
    final targetUid = _uid;
    final sessionAtStart = _sessionCheck;
    await _perform(
      _repository.sendVerification,
      success: AuthenticationNotice.verificationSent,
      isStillValid: () =>
          _uid == targetUid && _sessionCheck == sessionAtStart,
      onSucceeded: _startResendCooldown,
      onFailed: (reason) {
        if (reason == AuthFailureReason.tooManyRequests) {
          _startResendCooldown();
        }
      },
    );
  }

  void _startResendCooldown() {
    final seconds = verificationResendCooldown.inSeconds;
    if (seconds <= 0 || _disposed) return;
    _resendCooldownTimer?.cancel();
    _resendCooldownSecondsRemaining = seconds;
    _resendCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed || _resendCooldownSecondsRemaining <= 1) {
        timer.cancel();
        if (identical(_resendCooldownTimer, timer)) {
          _resendCooldownTimer = null;
        }
        _resendCooldownSecondsRemaining = 0;
      } else {
        _resendCooldownSecondsRemaining--;
      }
      if (!_disposed) notifyListeners();
    });
  }

  void _cancelResendCooldown() {
    _resendCooldownTimer?.cancel();
    _resendCooldownTimer = null;
    _resendCooldownSecondsRemaining = 0;
  }

  Future<void> resetPassword(String email) => _perform(
    () => _repository.sendPasswordReset(email),
    success: AuthenticationNotice.passwordResetSent,
  );

  bool get supportsPasswordReauth => _repository is ReauthenticationCapable;

  Future<bool> reauthenticateWithPassword(String password) async {
    if (_repository case final ReauthenticationCapable reauth) {
      var succeeded = false;
      await _perform(
        () => reauth.reauthenticateWithPassword(password),
        onSucceeded: () => succeeded = true,
      );
      return succeeded;
    }
    return false;
  }

  Future<void> refresh() => _perform(_checkSession);

  Future<void> signOut() async {
    if (_disposed) return;
    final op = ++_opGeneration;
    _sessionCheck++;
    _cancelResendCooldown();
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
    bool Function()? isStillValid,
    VoidCallback? onSucceeded,
    ValueChanged<AuthFailureReason>? onFailed,
  }) async {
    if (_working || _disposed) return;
    final op = ++_opGeneration;
    _working = true;
    _notice = AuthenticationNotice.none;
    _failureReason = null;
    notifyListeners();
    try {
      await action();
      if (_disposed ||
          op != _opGeneration ||
          (isStillValid != null && !isStillValid())) {
        return;
      }
      _notice = success;
      onSucceeded?.call();
    } on AuthFailure catch (failure) {
      if (_disposed ||
          op != _opGeneration ||
          (isStillValid != null && !isStillValid())) {
        return;
      }
      _notice = AuthenticationNotice.failed;
      _failureReason = failure.reason;
      onFailed?.call(failure.reason);
    } catch (_) {
      if (_disposed ||
          op != _opGeneration ||
          (isStillValid != null && !isStillValid())) {
        return;
      }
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
    _cancelResendCooldown();
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
