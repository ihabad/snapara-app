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

enum AuthenticationNotice {
  none,
  failed,
  verificationSent,
  passwordResetSent,
  passwordResetCompleted,
}

final class AuthenticationController extends ChangeNotifier {
  AuthenticationController(
    this._repository, {
    this.verificationResendCooldown = const Duration(seconds: 60),
  }) {
    _subscription = _repository.accountChanges.listen(
      (uid) {
        if (_signingOut && uid == null) {
          return;
        }
        final previousUid = _uid;
        _uid = uid;
        if (previousUid != uid) {
          _opGeneration++;
          _signingOut = false;
          _working = false;
          _cancelResendCooldown();
          _notice = AuthenticationNotice.none;
          _failureReason = null;
        }
        unawaited(_checkSession());
      },
      onError: (Object _) {
        _sessionCheck++;
        _opGeneration++;
        _signingOut = false;
        _working = false;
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
  bool _signingOut = false;
  int _resendCooldownSecondsRemaining = 0;
  Timer? _resendCooldownTimer;
  AuthenticationStage _stage = AuthenticationStage.checking;
  AuthenticationNotice _notice = AuthenticationNotice.none;
  AuthFailureReason? _failureReason;

  String? _draftRegistrationName;
  String? _draftRegistrationEmail;
  String? _draftLoginEmail;
  String? _lastAuthEntryRoute;
  String? _pendingSignedOutRoute;
  String? _recoveryEmail;
  String? _verifiedResetCode;

  AuthenticationStage get stage => _stage;
  AuthenticationNotice get notice => _notice;
  AuthFailureReason? get failureReason => _failureReason;
  bool get working => _working;
  bool get signingOut => _signingOut;
  int get resendCooldownSecondsRemaining => _resendCooldownSecondsRemaining;
  bool get canResendVerification =>
      !_working && !_disposed && _resendCooldownSecondsRemaining == 0;
  String? get uid => _stage == AuthenticationStage.verified ? _uid : null;
  String? get cachedUid =>
      _stage == AuthenticationStage.verified ||
          _stage == AuthenticationStage.unavailable
      ? _uid
      : null;
  String? get email => _repository.currentEmail ?? _draftRegistrationEmail;
  String? get displayName {
    if (_overrideDisplayName != null && _overrideDisplayName!.isNotEmpty) {
      return _overrideDisplayName;
    }
    if (_repository case final DisplayNameReadable readable) {
      final raw = readable.currentDisplayName?.trim();
      if (raw != null && raw.isNotEmpty) return raw;
    }
    return null;
  }
  SignInMethod get connectedSignInMethod {
    if (_repository case final AccountProfileCapable profile) {
      return profile.connectedSignInMethod;
    }
    return SignInMethod.emailPassword;
  }
  String? _overrideDisplayName;
  String? get draftRegistrationName => _draftRegistrationName;
  String? get draftRegistrationEmail => _draftRegistrationEmail;
  String? get draftLoginEmail => _draftLoginEmail;
  String? get pendingSignedOutRoute => _pendingSignedOutRoute;
  String? get recoveryEmail => _recoveryEmail;
  String? get verifiedResetCode => _verifiedResetCode;

  void consumePendingSignedOutRoute() {
    _pendingSignedOutRoute = null;
  }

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
      if (verified) {
        _draftRegistrationName = null;
        _draftRegistrationEmail = null;
        _draftLoginEmail = null;
        _lastAuthEntryRoute = null;
        _pendingSignedOutRoute = null;
      }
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

  Future<void> signIn(String email, String password) {
    _lastAuthEntryRoute = '/sign-in';
    _draftLoginEmail = email.trim();
    return _perform(() => _repository.signIn(email, password));
  }

  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) {
    _lastAuthEntryRoute = '/register';
    _draftRegistrationEmail = email.trim();
    _draftRegistrationName = displayName?.trim();
    return _perform(
      () => _repository.register(email, password, displayName: displayName),
    );
  }

  Future<void> signInWithGoogle() => _perform(_repository.signInWithGoogle);

  Future<void> signInWithApple() => _perform(_repository.signInWithApple);

  Future<bool> verifyEmailCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      _notice = AuthenticationNotice.failed;
      _failureReason = AuthFailureReason.invalidCode;
      notifyListeners();
      return false;
    }
    final targetUid = _uid;
    final sessionAtStart = _sessionCheck;
    var verified = false;
    await _perform(
      () async {
        if (_repository case final OtpVerificationCapable otp) {
          await otp.verifyEmailCode(trimmed);
        }
        final currentUid = _uid;
        if (currentUid == null) {
          throw const AuthFailure(AuthFailureReason.sessionInvalidated);
        }
        final isVerified = await _repository.checkEmailVerification(currentUid);
        if (!isVerified) {
          throw const AuthFailure(AuthFailureReason.invalidCode);
        }
        verified = true;
      },
      isStillValid: () =>
          _uid == targetUid && _sessionCheck == sessionAtStart,
      onSucceeded: () {
        if (verified) {
          _draftRegistrationName = null;
          _draftRegistrationEmail = null;
          _draftLoginEmail = null;
          _lastAuthEntryRoute = null;
          _pendingSignedOutRoute = null;
          _stage = AuthenticationStage.verified;
        }
      },
    );
    return verified;
  }

  Future<bool> editPendingEmail() async {
    final currentEmail = email?.trim();
    if (currentEmail != null && currentEmail.isNotEmpty) {
      _draftRegistrationEmail = currentEmail;
    }
    final currentName = displayName?.trim();
    if ((_draftRegistrationName == null || _draftRegistrationName!.isEmpty) &&
        currentName != null &&
        currentName.isNotEmpty) {
      _draftRegistrationName = currentName;
    }
    _pendingSignedOutRoute = '/register';
    await signOut();
    if (_stage != AuthenticationStage.signedOut) {
      _pendingSignedOutRoute = null;
      return false;
    }
    return true;
  }

  Future<String?> returnFromPendingVerification() async {
    final target = switch (_lastAuthEntryRoute) {
      '/sign-in' => '/sign-in',
      '/register' => '/register',
      _ => '/welcome',
    };
    final currentEmail = email?.trim();
    if (target == '/register') {
      if (currentEmail != null && currentEmail.isNotEmpty) {
        _draftRegistrationEmail = currentEmail;
      }
      final currentName = displayName?.trim();
      if ((_draftRegistrationName == null || _draftRegistrationName!.isEmpty) &&
          currentName != null &&
          currentName.isNotEmpty) {
        _draftRegistrationName = currentName;
      }
    } else if (target == '/sign-in') {
      if (currentEmail != null && currentEmail.isNotEmpty) {
        _draftLoginEmail = currentEmail;
      }
    }
    _pendingSignedOutRoute = target;
    await signOut();
    if (_stage != AuthenticationStage.signedOut) {
      _pendingSignedOutRoute = null;
      return null;
    }
    return target;
  }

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

  Future<bool> resetPassword(String email) async {
    final normalized = email.trim();
    _recoveryEmail = normalized;
    _verifiedResetCode = null;
    var sent = false;
    await _perform(
      () => _repository.sendPasswordReset(normalized),
      success: AuthenticationNotice.passwordResetSent,
      onSucceeded: () {
        sent = true;
        _startResendCooldown();
      },
      onFailed: (reason) {
        if (reason == AuthFailureReason.tooManyRequests) {
          _startResendCooldown();
        }
      },
    );
    return sent;
  }

  Future<void> resendPasswordResetCode() async {
    final target = _recoveryEmail;
    if (target == null ||
        target.isEmpty ||
        _working ||
        _disposed ||
        _resendCooldownSecondsRemaining > 0) {
      return;
    }
    await _perform(
      () => _repository.sendPasswordReset(target),
      success: AuthenticationNotice.passwordResetSent,
      onSucceeded: _startResendCooldown,
      onFailed: (reason) {
        if (reason == AuthFailureReason.tooManyRequests) {
          _startResendCooldown();
        }
      },
    );
  }

  Future<bool> verifyPasswordResetCode(String code) async {
    final target = _recoveryEmail;
    final trimmed = code.trim();
    if (target == null || target.isEmpty || trimmed.isEmpty) {
      _notice = AuthenticationNotice.failed;
      _failureReason = AuthFailureReason.invalidCode;
      notifyListeners();
      return false;
    }
    var verified = false;
    await _perform(
      () async {
        if (_repository case final OtpVerificationCapable otp) {
          await otp.verifyPasswordResetCode(target, trimmed);
          verified = true;
        } else {
          throw const AuthFailure(AuthFailureReason.unavailable);
        }
      },
      onSucceeded: () {
        if (verified) {
          _verifiedResetCode = trimmed;
        }
      },
    );
    return verified;
  }

  Future<bool> confirmNewPassword(String newPassword) async {
    final target = _recoveryEmail;
    final code = _verifiedResetCode;
    if (target == null || target.isEmpty || code == null || code.isEmpty) {
      _notice = AuthenticationNotice.failed;
      _failureReason = AuthFailureReason.codeExpired;
      notifyListeners();
      return false;
    }
    var completed = false;
    await _perform(
      () async {
        if (_repository case final OtpVerificationCapable otp) {
          await otp.confirmPasswordReset(
            email: target,
            code: code,
            newPassword: newPassword,
          );
          completed = true;
        } else {
          throw const AuthFailure(AuthFailureReason.unavailable);
        }
      },
      success: AuthenticationNotice.passwordResetCompleted,
      onSucceeded: () {
        _recoveryEmail = null;
        _verifiedResetCode = null;
        _cancelResendCooldown();
      },
    );
    return completed;
  }

  void clearRecoveryFlow() {
    _recoveryEmail = null;
    _verifiedResetCode = null;
    _cancelResendCooldown();
    clearNotice();
  }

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

  Future<bool> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (_repository case final AccountProfileCapable profile) {
      var ok = false;
      await _perform(
        () => profile.updateDisplayName(trimmed),
        onSucceeded: () {
          _overrideDisplayName = trimmed;
          ok = true;
        },
      );
      return ok;
    }
    _overrideDisplayName = trimmed;
    notifyListeners();
    return true;
  }

  Future<bool> requestEmailChange(String newEmail) async {
    if (_repository case final AccountProfileCapable profile) {
      var ok = false;
      await _perform(
        () => profile.requestEmailChange(newEmail.trim()),
        onSucceeded: () => ok = true,
      );
      return ok;
    }
    _notice = AuthenticationNotice.failed;
    _failureReason = AuthFailureReason.unavailable;
    notifyListeners();
    return false;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_repository case final AccountProfileCapable profile) {
      var ok = false;
      await _perform(
        () => profile.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
        onSucceeded: () => ok = true,
      );
      return ok;
    }
    _notice = AuthenticationNotice.failed;
    _failureReason = AuthFailureReason.unavailable;
    notifyListeners();
    return false;
  }

  Future<void> refresh() => _perform(_checkSession);

  Future<void> signOut() async {
    if (_disposed || _signingOut) return;
    final op = ++_opGeneration;
    _sessionCheck++;
    _cancelResendCooldown();
    _uid = null;
    _signingOut = true;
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
        _signingOut = false;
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
