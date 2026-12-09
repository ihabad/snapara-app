import 'device_presence.dart';
import 'private_photo_retention.dart';
import 'private_storage.dart';

enum DeletionScope { localVault, accountAndAssociatedData }

enum PrivacyOperationDenial {
  protectedSessionRequired,
  confirmationRequired,
  onlineReauthenticationRequired,
  invalidRecoverySource,
  destinationRequired,
  emptySelection,
  invalidSelection,
}

typedef ValidatedRecoverySource = ({
  StorageIdentity account,
  bool archiveAuthenticated,
  bool stagedOriginalsVerified,
  bool usesFreshDeviceKeys,
});

abstract final class PrivacyOperationPolicy {
  static PrivacyOperationDenial? checkDeletion({
    required DeletionScope scope,
    required StorageIdentity account,
    required DevicePresence presence,
    required bool confirmed,
    required StorageIdentity? freshlyReauthenticatedAccount,
  }) {
    if (!presence.permits(account)) {
      return PrivacyOperationDenial.protectedSessionRequired;
    }
    if (!confirmed) return PrivacyOperationDenial.confirmationRequired;
    if (scope == DeletionScope.accountAndAssociatedData &&
        freshlyReauthenticatedAccount != account) {
      return PrivacyOperationDenial.onlineReauthenticationRequired;
    }
    return null;
  }

  /// Source facts must come from the native archive verifier. This permission
  /// check does not validate archives or promote a staged vault.
  static PrivacyOperationDenial? checkRecoveryPromotion({
    required StorageIdentity account,
    required DevicePresence presence,
    required ValidatedRecoverySource source,
    required bool confirmed,
  }) {
    if (!presence.permits(account)) {
      return PrivacyOperationDenial.protectedSessionRequired;
    }
    if (!confirmed) return PrivacyOperationDenial.confirmationRequired;
    if (source.account != account ||
        !source.archiveAuthenticated ||
        !source.stagedOriginalsVerified ||
        !source.usesFreshDeviceKeys) {
      return PrivacyOperationDenial.invalidRecoverySource;
    }
    return null;
  }
}

final class ApprovedOriginalExport {
  ApprovedOriginalExport._(this.account, this._lease, this.originalIds);

  final StorageIdentity account;
  final Object _lease;
  final List<String> originalIds;

  /// The provider capability and reviewed selection are resolved outside this
  /// policy. This returns authorization for the current foreground lease only.
  static ({ApprovedOriginalExport? scope, PrivacyOperationDenial? denied})
  prepare({
    required StorageIdentity account,
    required DevicePresence presence,
    required Iterable<PrivatePhotoRetention> reviewedSelection,
    required bool destinationSelected,
    required bool confirmedUnencryptedWithMetadata,
  }) {
    final lease = presence.leaseFor(account);
    if (lease == null) {
      return (
        scope: null,
        denied: PrivacyOperationDenial.protectedSessionRequired,
      );
    }
    if (!destinationSelected) {
      return (scope: null, denied: PrivacyOperationDenial.destinationRequired);
    }
    if (!confirmedUnencryptedWithMetadata) {
      return (scope: null, denied: PrivacyOperationDenial.confirmationRequired);
    }
    final originals = <String>{};
    for (final photo in reviewedSelection) {
      if (!photo.eligibleForNewArchive(account) ||
          !originals.add(photo.originalId)) {
        return (scope: null, denied: PrivacyOperationDenial.invalidSelection);
      }
    }
    if (originals.isEmpty) {
      return (scope: null, denied: PrivacyOperationDenial.emptySelection);
    }
    return (
      scope: ApprovedOriginalExport._(
        account,
        lease,
        List.unmodifiable(originals),
      ),
      denied: null,
    );
  }

  bool isCurrent(DevicePresence presence) =>
      identical(_lease, presence.leaseFor(account));
}
