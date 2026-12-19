import 'dart:convert';

import '../../reports/domain/studio_models.dart';

const int kTransformationVideoCostCredits = 500;
const int kTransformationVideoMaxSeconds = 60;
const List<int> kTransformationVideoDurations = [15, 30, 60];
const int kCreditPackCredits = 500;
const double kCreditPackPriceUsd = 1.99;

/// A saved on-device transformation video derived from encrypted SQLCipher
/// `saved_studio_projects`, with a single cover photo and duration capped at 60s.
final class TransformationVideoRecord {
  const TransformationVideoRecord({
    required this.id,
    required this.journeyId,
    required this.title,
    required this.createdAt,
    required this.durationSeconds,
    required this.coverPhotoId,
    required this.photoIds,
    required this.status,
  });

  final String id;
  final String journeyId;
  final String title;
  final DateTime createdAt;
  final int durationSeconds;
  final String? coverPhotoId;
  final List<String> photoIds;
  final StudioProjectStatus status;

  static TransformationVideoRecord? fromSavedProject(
    SavedStudioProject project,
  ) {
    if (project.kind != StudioProjectKind.automovie &&
        project.kind != StudioProjectKind.lifemovie) {
      return null;
    }
    var durationSeconds = 30;
    String? coverPhotoId;
    var photoIds = <String>[];
    try {
      final decoded = jsonDecode(project.configJson);
      if (decoded is Map<String, dynamic>) {
        final rawTarget = (decoded['targetDurationSeconds'] as num?)?.toInt();
        if (rawTarget != null && rawTarget > 0) {
          durationSeconds = rawTarget.clamp(1, kTransformationVideoMaxSeconds);
        }
        final rawCover = decoded['coverPhotoId'] as String?;
        if (rawCover != null && rawCover.isNotEmpty) {
          coverPhotoId = rawCover;
        }
        final rawFrames = decoded['frameIds'];
        if (rawFrames is List) {
          final parsed = <String>[];
          for (final entry in rawFrames) {
            if (entry is Map && entry['id'] is String) {
              if (entry['included'] != false) {
                parsed.add(entry['id'] as String);
              }
            } else if (entry is String && entry.isNotEmpty) {
              parsed.add(entry);
            }
          }
          photoIds = parsed;
        }
      }
    } catch (_) {
      // Fall back to safe defaults without crashing on legacy config JSON.
    }
    coverPhotoId ??= photoIds.isNotEmpty ? photoIds.last : null;
    return TransformationVideoRecord(
      id: project.id,
      journeyId: project.journeyId,
      title: project.title,
      createdAt: project.createdAt,
      durationSeconds: durationSeconds.clamp(1, kTransformationVideoMaxSeconds),
      coverPhotoId: coverPhotoId,
      photoIds: List<String>.unmodifiable(photoIds),
      status: project.status,
    );
  }
}

final class CreditsBalance {
  const CreditsBalance({
    required this.credits,
    required this.remoteVerified,
  });

  final int credits;
  final bool remoteVerified;
}

enum CreditReservationOutcome {
  reserved,
  insufficientCredits,
  unavailable,
  failed,
}

final class CreditReservationResult {
  const CreditReservationResult({
    required this.outcome,
    this.reservationId,
    this.remainingCredits,
  });

  final CreditReservationOutcome outcome;
  final String? reservationId;
  final int? remainingCredits;
}

enum CreditPackPurchaseStatus {
  purchased,
  pendingStoreDeployment,
  cancelled,
  unavailable,
}

final class CreditPackPurchaseResult {
  const CreditPackPurchaseResult({
    required this.status,
    this.updatedCredits,
  });

  final CreditPackPurchaseStatus status;
  final int? updatedCredits;
}

final class CreditHistoryEntry {
  const CreditHistoryEntry({
    required this.id,
    required this.description,
    required this.deltaCredits,
    required this.occurredAtUtc,
    this.isRefund = false,
  });

  final String id;
  final String description;
  final int deltaCredits;
  final DateTime occurredAtUtc;
  final bool isRefund;
}

/// Optional read-only credit ledger history boundary.
abstract interface class CreditHistoryCapable {
  Future<List<CreditHistoryEntry>> fetchCreditHistory(String uid);
}

/// Typed, server-authoritative boundary for credit balances and atomic
/// idempotent video-creation reservations (`reserve -> render -> commit/refund`).
abstract interface class CreditsRepository {
  Future<CreditsBalance> fetchBalance(String uid);

  Future<CreditReservationResult> reserveForVideo({
    required String uid,
    required String requestId,
    int amount = kTransformationVideoCostCredits,
  });

  Future<void> commitReservation({
    required String uid,
    required String reservationId,
  });

  Future<void> refundReservation({
    required String uid,
    required String reservationId,
  });

  Future<CreditPackPurchaseResult> purchaseCreditPack500(String uid);
}

/// Fail-closed default until trusted server/billing Cloud Functions are
/// deployed. Never invents free credits or fakes a billing charge.
final class PendingRemoteCreditsRepository
    implements CreditsRepository, CreditHistoryCapable {
  const PendingRemoteCreditsRepository();

  @override
  Future<List<CreditHistoryEntry>> fetchCreditHistory(String uid) async =>
      const <CreditHistoryEntry>[];

  @override
  Future<CreditsBalance> fetchBalance(String uid) async =>
      const CreditsBalance(credits: 0, remoteVerified: false);

  @override
  Future<CreditReservationResult> reserveForVideo({
    required String uid,
    required String requestId,
    int amount = kTransformationVideoCostCredits,
  }) async => const CreditReservationResult(
    outcome: CreditReservationOutcome.insufficientCredits,
    remainingCredits: 0,
  );

  @override
  Future<void> commitReservation({
    required String uid,
    required String reservationId,
  }) async {}

  @override
  Future<void> refundReservation({
    required String uid,
    required String reservationId,
  }) async {}

  @override
  Future<CreditPackPurchaseResult> purchaseCreditPack500(String uid) async =>
      const CreditPackPurchaseResult(
        status: CreditPackPurchaseStatus.pendingStoreDeployment,
        updatedCredits: 0,
      );
}
