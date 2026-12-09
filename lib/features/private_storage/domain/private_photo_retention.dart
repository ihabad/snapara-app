import 'private_storage.dart';

enum PhotoRetentionState { active, restorable, expired, timeUnavailable }

/// Metadata comes from the protected catalog. Wall time must be validated by
/// the caller before it is used for retention, export, or permanent erasure.
final class PrivatePhotoRetention {
  const PrivatePhotoRetention._(this.owner, this.originalId, this.removedAt);

  factory PrivatePhotoRetention.active(
    StorageIdentity owner,
    String originalId,
  ) => PrivatePhotoRetention._(owner, originalId, null);

  static const maximumRecovery = Duration(days: 30);

  final StorageIdentity owner;
  final String originalId;
  final DateTime? removedAt;

  DateTime? get purgeAt => removedAt?.add(maximumRecovery);

  PrivatePhotoRetention moveToRecentlyDeleted(DateTime validatedNow) {
    // An already-deleted row keeps its original deadline when retried.
    return removedAt == null
        ? PrivatePhotoRetention._(owner, originalId, validatedNow.toUtc())
        : this;
  }

  PhotoRetentionState stateAt(DateTime? validatedNow) {
    final removed = removedAt;
    if (removed == null) return PhotoRetentionState.active;
    if (validatedNow == null || validatedNow.isBefore(removed)) {
      return PhotoRetentionState.timeUnavailable;
    }
    return validatedNow.isBefore(purgeAt!)
        ? PhotoRetentionState.restorable
        : PhotoRetentionState.expired;
  }

  bool eligibleForRestore(StorageIdentity account, DateTime? validatedNow) =>
      owner == account &&
      stateAt(validatedNow) == PhotoRetentionState.restorable;

  /// Both ordinary original ZIP export and new encrypted backups exclude trash.
  bool eligibleForNewArchive(StorageIdentity account) =>
      account == owner && removedAt == null;
}
