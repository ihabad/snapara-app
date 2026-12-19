import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Supported native health platforms: Apple Health on iOS and Health Connect on
/// Android. Google Fit is explicitly excluded.
enum HealthPlatformService {
  appleHealth('apple_health'),
  healthConnect('health_connect'),
  unavailable('unavailable');

  const HealthPlatformService(this.storageKey);
  final String storageKey;

  static HealthPlatformService fromStorageKey(String? raw) => switch (raw) {
    'apple_health' => HealthPlatformService.appleHealth,
    'health_connect' => HealthPlatformService.healthConnect,
    _ => HealthPlatformService.unavailable,
  };

  static HealthPlatformService forCurrentPlatform(TargetPlatform platform) =>
      switch (platform) {
        TargetPlatform.iOS => HealthPlatformService.appleHealth,
        TargetPlatform.android => HealthPlatformService.healthConnect,
        _ => HealthPlatformService.unavailable,
      };
}

/// Optional health data domains supported by Screens 31–32.
enum HealthDataCategory {
  steps('steps'),
  activity('activity'),
  sleep('sleep'),
  weight('weight');

  const HealthDataCategory(this.storageKey);
  final String storageKey;
}

enum HealthPermissionStatus {
  granted('granted'),
  denied('denied'),
  notRequested('not_requested'),
  unavailable('unavailable');

  const HealthPermissionStatus(this.storageKey);
  final String storageKey;

  static HealthPermissionStatus fromStorageKey(String? raw) => switch (raw) {
    'granted' => HealthPermissionStatus.granted,
    'denied' => HealthPermissionStatus.denied,
    'not_requested' => HealthPermissionStatus.notRequested,
    _ => HealthPermissionStatus.unavailable,
  };
}

enum HealthConnectionStatus {
  connected('connected'),
  disconnected('disconnected'),
  unavailable('unavailable');

  const HealthConnectionStatus(this.storageKey);
  final String storageKey;

  static HealthConnectionStatus fromStorageKey(String? raw) => switch (raw) {
    'connected' => HealthConnectionStatus.connected,
    'disconnected' => HealthConnectionStatus.disconnected,
    _ => HealthConnectionStatus.unavailable,
  };
}

/// Strictly nullable range metrics read on-device from Apple Health or Health
/// Connect. Missing values stay `null` and are NEVER coerced to `0`.
final class HealthRangeMetrics {
  const HealthRangeMetrics({
    this.stepsTotal,
    this.activeMinutesTotal,
    this.sleepMinutesAvg,
    this.latestWeightGrams,
  });

  final int? stepsTotal;
  final int? activeMinutesTotal;
  final int? sleepMinutesAvg;
  final int? latestWeightGrams;

  bool get hasAnyData =>
      stepsTotal != null ||
      activeMinutesTotal != null ||
      sleepMinutesAvg != null ||
      latestWeightGrams != null;
}

final class HealthSyncSnapshot {
  const HealthSyncSnapshot({
    required this.service,
    required this.status,
    required this.platformAvailable,
    required this.permissions,
    this.lastSyncedAt,
  });

  factory HealthSyncSnapshot.unavailable(TargetPlatform platform) =>
      HealthSyncSnapshot(
        service: HealthPlatformService.forCurrentPlatform(platform),
        status: HealthConnectionStatus.unavailable,
        platformAvailable: false,
        permissions: const {
          HealthDataCategory.steps: HealthPermissionStatus.unavailable,
          HealthDataCategory.activity: HealthPermissionStatus.unavailable,
          HealthDataCategory.sleep: HealthPermissionStatus.unavailable,
          HealthDataCategory.weight: HealthPermissionStatus.unavailable,
        },
      );

  final HealthPlatformService service;
  final HealthConnectionStatus status;
  final bool platformAvailable;
  final Map<HealthDataCategory, HealthPermissionStatus> permissions;
  final DateTime? lastSyncedAt;

  int get grantedCount => permissions.values
      .where((p) => p == HealthPermissionStatus.granted)
      .length;
}

/// Typed local boundary for optional Apple Health (iOS) / Health Connect
/// (Android) integration. All health records stay strictly on-device.
abstract interface class HealthSyncRepository {
  Future<HealthSyncSnapshot> loadStatus();
  Future<HealthSyncSnapshot> connect(Set<HealthDataCategory> categories);
  Future<HealthSyncSnapshot> requestPermissions(
    Set<HealthDataCategory> categories,
  );
  Future<bool> openNativePermissions();
  Future<HealthSyncSnapshot> disconnect();
  Future<HealthRangeMetrics> readRangeMetrics({
    required DateTime start,
    required DateTime end,
  });
}

/// Platform channel adapter (`app.snapara/health_sync`) with an honest
/// unavailable fallback when native Health Connect / Apple Health permissions
/// are not installed or configured in the current build.
final class MethodChannelHealthSyncRepository implements HealthSyncRepository {
  MethodChannelHealthSyncRepository({
    MethodChannel? channel,
    this.platformOverride,
  }) : _channel = channel ?? const MethodChannel('app.snapara/health_sync');

  final MethodChannel _channel;
  final TargetPlatform? platformOverride;

  TargetPlatform get _platform => platformOverride ?? defaultTargetPlatform;

  @override
  Future<HealthSyncSnapshot> loadStatus() => _invokeSnapshot('loadStatus');

  @override
  Future<HealthSyncSnapshot> connect(Set<HealthDataCategory> categories) =>
      _invokeSnapshot('connect', {
        'categories': [for (final c in categories) c.storageKey],
      });

  @override
  Future<HealthSyncSnapshot> requestPermissions(
    Set<HealthDataCategory> categories,
  ) => _invokeSnapshot('requestPermissions', {
    'categories': [for (final c in categories) c.storageKey],
  });

  @override
  Future<bool> openNativePermissions() async {
    try {
      final result = await _channel.invokeMethod<bool>('openNativePermissions');
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<HealthSyncSnapshot> disconnect() => _invokeSnapshot('disconnect');

  @override
  Future<HealthRangeMetrics> readRangeMetrics({
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'readRangeMetrics',
        {
          'startMs': start.toUtc().millisecondsSinceEpoch,
          'endMs': end.toUtc().millisecondsSinceEpoch,
        },
      );
      if (raw == null) return const HealthRangeMetrics();
      return HealthRangeMetrics(
        stepsTotal: (raw['stepsTotal'] as num?)?.toInt(),
        activeMinutesTotal: (raw['activeMinutesTotal'] as num?)?.toInt(),
        sleepMinutesAvg: (raw['sleepMinutesAvg'] as num?)?.toInt(),
        latestWeightGrams: (raw['latestWeightGrams'] as num?)?.toInt(),
      );
    } on MissingPluginException {
      return const HealthRangeMetrics();
    } on PlatformException {
      return const HealthRangeMetrics();
    }
  }

  Future<HealthSyncSnapshot> _invokeSnapshot(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        method,
        arguments,
      );
      if (raw == null) return HealthSyncSnapshot.unavailable(_platform);
      final rawCategories = raw['categories'] as Map<Object?, Object?>?;
      final permissions = <HealthDataCategory, HealthPermissionStatus>{
        for (final category in HealthDataCategory.values)
          category: HealthPermissionStatus.fromStorageKey(
            rawCategories?[category.storageKey] as String?,
          ),
      };
      final lastSyncedMs = (raw['lastSyncedAtMs'] as num?)?.toInt();
      final providerRaw = raw['provider'] as String?;
      final service = providerRaw == null
          ? HealthPlatformService.forCurrentPlatform(_platform)
          : HealthPlatformService.fromStorageKey(providerRaw);
      return HealthSyncSnapshot(
        service: service,
        status: HealthConnectionStatus.fromStorageKey(raw['status'] as String?),
        platformAvailable: raw['platformAvailable'] == true,
        permissions: permissions,
        lastSyncedAt: lastSyncedMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(lastSyncedMs, isUtc: true),
      );
    } on MissingPluginException {
      return HealthSyncSnapshot.unavailable(_platform);
    } on PlatformException {
      return HealthSyncSnapshot.unavailable(_platform);
    }
  }
}
