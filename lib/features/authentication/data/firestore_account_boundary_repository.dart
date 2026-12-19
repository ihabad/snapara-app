import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/account_boundary.dart';

final class RemoteAccountSnapshot {
  const RemoteAccountSnapshot({
    required this.userExists,
    this.userData,
    required this.entitlementExists,
    this.entitlementData,
    required this.fromServer,
  });

  final bool userExists;
  final Map<String, Object?>? userData;
  final bool entitlementExists;
  final Map<String, Object?>? entitlementData;
  final bool fromServer;
}

typedef AccountSnapshotReader =
    Future<RemoteAccountSnapshot> Function(
      String uid, {
      required bool allowCacheFallback,
    });

typedef AccountCallableInvoker =
    Future<Map<String, Object?>> Function(
      String name, {
      Map<String, Object?> data,
    });

final class FirestoreAccountBoundaryRepository
    implements AccountBoundaryRepository, RemoteAccountLifecycleGateway {
  FirestoreAccountBoundaryRepository({
    this._firestore,
    this._functions,
    this._snapshotReader,
    this._callableInvoker,
    DateTime Function()? clockUtc,
    this._requestTimeout = const Duration(seconds: 20),
  }) : _clockUtc = clockUtc ?? (() => DateTime.now().toUtc());

  final FirebaseFirestore? _firestore;
  final FirebaseFunctions? _functions;
  final AccountSnapshotReader? _snapshotReader;
  final AccountCallableInvoker? _callableInvoker;
  final DateTime Function() _clockUtc;
  final Duration _requestTimeout;

  String? _cachedUid;
  String? _cachedObfuscatedAccountId;

  @override
  Future<AccountSummary?> fetchAccount(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return null;
    if (_cachedUid != trimmedUid) {
      _cachedUid = trimmedUid;
      _cachedObfuscatedAccountId = null;
    }

    var snapshot = await _readSnapshot(trimmedUid, allowCacheFallback: true);
    if (!snapshot.userExists && snapshot.fromServer) {
      await _provisionIfNeeded(trimmedUid);
      snapshot = await _readSnapshot(trimmedUid, allowCacheFallback: false);
    }
    if (!snapshot.userExists || snapshot.userData == null) {
      return null;
    }
    return _parseSummary(trimmedUid, snapshot, nowUtc: _clockUtc());
  }

  @override
  Future<String?> fetchObfuscatedAccountId(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return null;
    if (_cachedUid == trimmedUid && _cachedObfuscatedAccountId != null) {
      return _cachedObfuscatedAccountId;
    }
    _cachedUid = trimmedUid;
    _cachedObfuscatedAccountId = null;
    final result = await _invokeCallable('ensureAccountProvisioned');
    final obfuscated = _cleanOptionalString(result['obfuscatedAccountId']);
    if (_cachedUid == trimmedUid && obfuscated != null) {
      _cachedObfuscatedAccountId = obfuscated;
    }
    return obfuscated;
  }

  @override
  Future<RemoteAccountDeletionOutcome> deleteRemoteAccount() async {
    try {
      final result = await _invokeCallable('deleteUserAccount');
      if (result['deleted'] == true) {
        _cachedUid = null;
        _cachedObfuscatedAccountId = null;
        return RemoteAccountDeletionOutcome.deleted;
      }
      return RemoteAccountDeletionOutcome.failed;
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'failed-precondition') {
        return RemoteAccountDeletionOutcome.reauthRequired;
      }
      return RemoteAccountDeletionOutcome.failed;
    } catch (_) {
      return RemoteAccountDeletionOutcome.failed;
    }
  }

  Future<void> _provisionIfNeeded(String uid) async {
    try {
      final result = await _invokeCallable('ensureAccountProvisioned');
      final obfuscated = _cleanOptionalString(result['obfuscatedAccountId']);
      if (_cachedUid == uid && obfuscated != null) {
        _cachedObfuscatedAccountId = obfuscated;
      }
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        return;
      }
      rethrow;
    }
  }

  Future<RemoteAccountSnapshot> _readSnapshot(
    String uid, {
    required bool allowCacheFallback,
  }) async {
    if (_snapshotReader != null) {
      return _snapshotReader(uid, allowCacheFallback: allowCacheFallback);
    }
    final db = _firestore ?? FirebaseFirestore.instance;
    try {
      final results =
          await Future.wait<DocumentSnapshot<Map<String, Object?>>>([
            db
                .collection('users')
                .doc(uid)
                .get(const GetOptions(source: Source.server)),
            db
                .collection('entitlements')
                .doc(uid)
                .get(const GetOptions(source: Source.server)),
          ]).timeout(_requestTimeout);
      return RemoteAccountSnapshot(
        userExists: results[0].exists,
        userData: results[0].data(),
        entitlementExists: results[1].exists,
        entitlementData: results[1].data(),
        fromServer: true,
      );
    } catch (error) {
      if (!allowCacheFallback || !_isNetworkOrTimeout(error)) {
        rethrow;
      }
      final cached =
          await Future.wait<DocumentSnapshot<Map<String, Object?>>>([
            db
                .collection('users')
                .doc(uid)
                .get(const GetOptions(source: Source.cache)),
            db
                .collection('entitlements')
                .doc(uid)
                .get(const GetOptions(source: Source.cache)),
          ]).timeout(const Duration(seconds: 5));
      if (!cached[0].exists) {
        rethrow;
      }
      return RemoteAccountSnapshot(
        userExists: cached[0].exists,
        userData: cached[0].data(),
        entitlementExists: cached[1].exists,
        entitlementData: cached[1].data(),
        fromServer: false,
      );
    }
  }

  Future<Map<String, Object?>> _invokeCallable(
    String name, {
    Map<String, Object?> data = const <String, Object?>{},
  }) async {
    if (_callableInvoker != null) {
      return _callableInvoker(name, data: data);
    }
    final functions = _functions ?? FirebaseFunctions.instance;
    final callable = functions.httpsCallable(
      name,
      options: HttpsCallableOptions(timeout: _requestTimeout),
    );
    final response = await callable.call<Object?>(data).timeout(_requestTimeout);
    final raw = response.data;
    if (raw is Map<Object?, Object?>) {
      return raw.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    return const <String, Object?>{};
  }

  static AccountSummary _parseSummary(
    String uid,
    RemoteAccountSnapshot snapshot, {
    required DateTime nowUtc,
  }) {
    final userData = snapshot.userData ?? const <String, Object?>{};
    final rawStatus = _cleanOptionalString(userData['status']);
    final status = switch (rawStatus) {
      'active' => AccountStatus.active,
      'suspended' => AccountStatus.suspended,
      'deletionPending' => AccountStatus.deletionPending,
      _ => AccountStatus.unprovisioned,
    };

    final entData = snapshot.entitlementExists
        ? (snapshot.entitlementData ?? const <String, Object?>{})
        : const <String, Object?>{};
    final rawPlan = _cleanOptionalString(entData['plan']);
    final validUntil = _parseUtcDate(entData['validUntil']);
    final verifiedAt = _parseUtcDate(entData['verifiedAt']);

    // Fail closed: Pro requires active account, explicit 'pro' entitlement,
    // an unexpired future validUntil timestamp, and when offline cached,
    // bounded verification freshness <= 7 days without wall-clock rollback.
    final offlineGraceValid =
        snapshot.fromServer ||
        (verifiedAt != null &&
            !nowUtc.isBefore(verifiedAt) &&
            nowUtc.difference(verifiedAt) <= const Duration(days: 7));
    final paidTier = switch (rawPlan) {
      'pro' || 'premium' => PlanTier.pro,
      'premium_plus' || 'premiumPlus' => PlanTier.premiumPlus,
      _ => PlanTier.free,
    };
    final isPaidActive =
        status == AccountStatus.active &&
        paidTier.isPaid &&
        validUntil != null &&
        validUntil.isAfter(nowUtc) &&
        offlineGraceValid;

    return AccountSummary(
      uid: uid,
      status: status,
      plan: isPaidActive ? paidTier : PlanTier.free,
      username: _cleanOptionalString(userData['username']),
      displayName: _cleanOptionalString(userData['displayName']),
      validUntil: validUntil,
      verifiedAt: verifiedAt,
      remoteVerified: snapshot.fromServer,
    );
  }

  static bool _isNetworkOrTimeout(Object error) {
    if (error is TimeoutException) return true;
    if (error is FirebaseException) {
      return error.code == 'unavailable' ||
          error.code == 'deadline-exceeded' ||
          error.code == 'aborted';
    }
    return false;
  }

  static String? _cleanOptionalString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static DateTime? _parseUtcDate(Object? value) {
    if (value is Timestamp) {
      return value.toDate().toUtc();
    }
    if (value is DateTime) {
      return value.toUtc();
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }
}
