import 'package:flutter_test/flutter_test.dart';
import 'package:snapara_app/features/private_storage/domain/device_presence.dart';
import 'package:snapara_app/features/private_storage/domain/offline_access.dart';
import 'package:snapara_app/features/private_storage/domain/privacy_operation_policy.dart';
import 'package:snapara_app/features/private_storage/domain/private_photo_retention.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

const owner = (
  environment: StorageEnvironment.syntheticTest,
  account: 'fixture-first',
);
const other = (
  environment: StorageEnvironment.syntheticTest,
  account: 'fixture-second',
);
const otherEnvironment = (
  environment: StorageEnvironment.syntheticPreview,
  account: 'fixture-first',
);
final started = DateTime.utc(2026, 12, 8);
const initialUptime = Duration(hours: 1);

OfflineClockSample clockAt(
  Duration after, {
  int boot = 4,
  Duration shift = Duration.zero,
}) => (
  bootSession: boot,
  elapsed: initialUptime + after,
  wallTime: started.add(after + shift),
);

DevicePresence foreground({DeviceSecurity security = DeviceSecurity.ready}) =>
    DevicePresence()
      ..selectAccount(owner)
      ..updateSecurity(security)
      ..setVisibility(PrivateAppVisibility.foreground);

DevicePresence unlocked() {
  final presence = foreground();
  presence.complete(presence.begin()!, authenticated: true);
  return presence;
}

OfflineGrantSession authorizedGrant() {
  final session = OfflineGrantSession()..selectAccount(owner);
  session.finishVerification(
    session.beginVerification()!,
    outcome: AccountVerificationOutcome.authoritativeVerified,
    clock: clockAt(Duration.zero),
  );
  return session;
}

void main() {
  test('only fresh authoritative verification issues access and cached or failed attempts never renew it', () {
    final session = OfflineGrantSession()..selectAccount(owner);
    session.finishVerification(
      session.beginVerification()!,
      outcome: AccountVerificationOutcome.cachedOnly,
      clock: clockAt(Duration.zero),
    );
    expect(session.grant, isNull);
    final initial = authorizedGrant();
    final originalGrant = initial.grant;
    for (final outcome in [
      AccountVerificationOutcome.cachedOnly,
      AccountVerificationOutcome.unavailable,
    ]) {
      initial.finishVerification(
        initial.beginVerification()!,
        outcome: outcome,
        clock: clockAt(const Duration(days: 3)),
      );
      expect(initial.grant, same(originalGrant));
    }
    initial.finishVerification(
      initial.beginVerification()!,
      outcome: AccountVerificationOutcome.authoritativeVerified,
    );
    expect(initial.grant, isNull);
  });

  test(
    'offline access expires at seven days and needs a fresh device unlock',
    () {
      final grant = authorizedGrant().grant;
      final presence = unlocked();
      OfflineAccessDecision evaluate(Duration after) =>
          OfflineAccessPolicy.evaluate(
            account: owner,
            grant: grant,
            now: clockAt(after),
            presence: presence,
          );

      expect(
        evaluate(const Duration(days: 7) - const Duration(milliseconds: 1)),
        OfflineAccessDecision.allowed,
      );
      expect(evaluate(const Duration(days: 7)), OfflineAccessDecision.expired);
      presence.setVisibility(PrivateAppVisibility.background);
      expect(
        evaluate(const Duration(hours: 1)),
        OfflineAccessDecision.deviceLocked,
      );
    },
  );

  test('fails closed on reboot, unknown time, backwards monotonic time and wall changes', () {
    final presence = unlocked();
    final grant = authorizedGrant().grant;
    for (final sample in [
      null,
      clockAt(const Duration(hours: 2), boot: 5),
      clockAt(const Duration(hours: 2), boot: -1),
      clockAt(const Duration(minutes: -1)),
      clockAt(const Duration(hours: 2), shift: const Duration(hours: -1)),
      clockAt(const Duration(hours: 2), shift: const Duration(hours: 1)),
    ]) {
      expect(
        OfflineAccessPolicy.evaluate(
          account: owner,
          grant: grant,
          now: sample,
          presence: presence,
        ),
        OfflineAccessDecision.unverifiableTime,
      );
    }
    expect(
      OfflineAccessPolicy.evaluate(
        account: owner,
        grant: grant,
        now: clockAt(
          const Duration(days: 7),
          shift: const Duration(seconds: -1),
        ),
        presence: presence,
      ),
      OfflineAccessDecision.expired,
    );
  });

  test('rejects foreign accounts and environments, superseded verification and revocation', () {
    final session = authorizedGrant();
    final grant = session.grant;
    for (final foreign in [other, otherEnvironment]) {
      expect(
        OfflineAccessPolicy.evaluate(
          account: foreign,
          grant: grant,
          now: clockAt(Duration.zero),
          presence: unlocked(),
        ),
        OfflineAccessDecision.wrongAccount,
      );
    }
    final stale = session.beginVerification()!;
    session.selectAccount(other);
    session.selectAccount(owner);
    session.finishVerification(
      stale,
      outcome: AccountVerificationOutcome.authoritativeVerified,
      clock: clockAt(Duration.zero),
    );
    expect(session.grant, isNull);
    final revoked = authorizedGrant();
    revoked.finishVerification(
      revoked.beginVerification()!,
      outcome: AccountVerificationOutcome.authoritativeDenied,
    );
    expect(revoked.grant, isNull);
    final pending = revoked.beginVerification()!;
    revoked.revoke();
    revoked.finishVerification(
      pending,
      outcome: AccountVerificationOutcome.authoritativeVerified,
      clock: clockAt(Duration.zero),
    );
    expect(revoked.grant, isNull);
  });

  test('device security refuses missing credentials, unavailable authentication or a locked OS', () {
    for (final security in [
      DeviceSecurity.credentialRequired,
      DeviceSecurity.unavailable,
      DeviceSecurity.locked,
    ]) {
      final presence = foreground(security: security);
      expect(presence.begin(), isNull);
      expect(presence.permits(owner), isFalse);
    }
  });

  test('one native prompt can finish while inactive but access waits for foreground', () {
    final presence = foreground();
    final request = presence.begin()!;
    expect(presence.begin(), isNull);
    presence.setVisibility(PrivateAppVisibility.inactive);
    presence.complete(request, authenticated: true);
    expect(presence.permits(owner), isFalse);
    expect(presence.begin(), isNull);
    presence.setVisibility(PrivateAppVisibility.foreground);
    expect(presence.permits(owner), isTrue);
  });

  test('cancellation, background, credential change and account switch revoke app-lock requests', () {
    final presence = foreground();
    presence.complete(presence.begin()!, authenticated: false);
    expect(presence.permits(owner), isFalse);
    final old = presence.begin()!;
    presence.setVisibility(PrivateAppVisibility.background);
    presence.setVisibility(PrivateAppVisibility.foreground);
    presence.complete(old, authenticated: true);
    expect(presence.permits(owner), isFalse);
    presence.complete(presence.begin()!, authenticated: true);
      presence.updateSecurity(DeviceSecurity.ready);
      expect(presence.permits(owner), isTrue);
      presence.revoke();
    expect(presence.permits(owner), isFalse);
    final switched = presence.begin()!;
    presence.selectAccount(other);
    presence.selectAccount(owner);
    presence.complete(switched, authenticated: true);
    expect(presence.permits(owner), isFalse);
  });

  test('trash expires exactly at day 30, cannot be renewed by retry, and hides bad time', () {
    final photo = PrivatePhotoRetention.active(owner, 'original');
    final trashed = photo.moveToRecentlyDeleted(started);
    final expiry = started.add(const Duration(days: 30));
    expect(trashed.purgeAt, expiry);
    expect(
      trashed.moveToRecentlyDeleted(started.add(const Duration(days: 10))),
      same(trashed),
    );
    expect(
      trashed.eligibleForRestore(
        owner,
        expiry.subtract(const Duration(seconds: 1)),
      ),
      isTrue,
    );
    expect(trashed.stateAt(expiry), PhotoRetentionState.expired);
    expect(trashed.stateAt(null), PhotoRetentionState.timeUnavailable);
    expect(
      trashed.eligibleForRestore(
        owner,
        started.subtract(const Duration(seconds: 1)),
      ),
      isFalse,
    );
    expect(trashed.eligibleForRestore(other, started), isFalse);
    expect(trashed.eligibleForNewArchive(owner), isFalse);
    expect(photo.eligibleForNewArchive(owner), isTrue);
  });

  test(
    'ZIP approval requires exact active scope, destination and disclosure',
    () {
      final presence = unlocked();
      final photo = PrivatePhotoRetention.active(owner, 'original');
      ({ApprovedOriginalExport? scope, PrivacyOperationDenial? denied}) plan(
        List<PrivatePhotoRetention> selection, {
        bool destination = true,
        bool confirmed = true,
      }) => ApprovedOriginalExport.prepare(
        account: owner,
        presence: presence,
        reviewedSelection: selection,
        destinationSelected: destination,
        confirmedUnencryptedWithMetadata: confirmed,
      );

      expect(
        plan([photo], destination: false).denied,
        PrivacyOperationDenial.destinationRequired,
      );
      expect(
        plan([photo], confirmed: false).denied,
        PrivacyOperationDenial.confirmationRequired,
      );
      expect(
        plan([photo, photo.moveToRecentlyDeleted(started)]).denied,
        PrivacyOperationDenial.invalidSelection,
      );
      expect(
        plan([photo, photo]).denied,
        PrivacyOperationDenial.invalidSelection,
      );
      expect(
        plan([PrivatePhotoRetention.active(other, 'different')]).denied,
        PrivacyOperationDenial.invalidSelection,
      );
      expect(plan([]).denied, PrivacyOperationDenial.emptySelection);
      final approved = plan([photo]).scope!;
      expect(approved.originalIds, ['original']);
      expect(approved.isCurrent(presence), isTrue);
      presence.setVisibility(PrivateAppVisibility.background);
      presence.setVisibility(PrivateAppVisibility.foreground);
      presence.complete(presence.begin()!, authenticated: true);
      expect(approved.isCurrent(presence), isFalse);
    },
  );

  test('local erase and account deletion have different authorization requirements', () {
    final presence = unlocked();
    PrivacyOperationDenial? decide(
      DeletionScope scope,
      StorageIdentity? reauth, {
      bool confirmed = true,
    }) => PrivacyOperationPolicy.checkDeletion(
      scope: scope,
      account: owner,
      presence: presence,
      confirmed: confirmed,
      freshlyReauthenticatedAccount: reauth,
    );

    expect(
      decide(DeletionScope.localVault, null, confirmed: false),
      PrivacyOperationDenial.confirmationRequired,
    );
    expect(decide(DeletionScope.localVault, null), isNull);
    expect(
      decide(DeletionScope.accountAndAssociatedData, other),
      PrivacyOperationDenial.onlineReauthenticationRequired,
    );
    expect(decide(DeletionScope.accountAndAssociatedData, owner), isNull);
    presence.updateSecurity(DeviceSecurity.locked);
    expect(
      decide(DeletionScope.accountAndAssociatedData, owner),
      PrivacyOperationDenial.protectedSessionRequired,
    );
  });

  test('recovery requires explicit approval and verified same-account staging with fresh keys', () {
    final presence = unlocked();
    PrivacyOperationDenial? decide({
      StorageIdentity account = owner,
      bool authenticated = true,
      bool originalsVerified = true,
      bool freshKeys = true,
      bool confirmed = true,
    }) => PrivacyOperationPolicy.checkRecoveryPromotion(
      account: owner,
      presence: presence,
      confirmed: confirmed,
      source: (
        account: account,
        archiveAuthenticated: authenticated,
        stagedOriginalsVerified: originalsVerified,
        usesFreshDeviceKeys: freshKeys,
      ),
    );

    expect(
      decide(confirmed: false),
      PrivacyOperationDenial.confirmationRequired,
    );
    expect(
      decide(account: other),
      PrivacyOperationDenial.invalidRecoverySource,
    );
    expect(
      decide(authenticated: false),
      PrivacyOperationDenial.invalidRecoverySource,
    );
    expect(
      decide(originalsVerified: false),
      PrivacyOperationDenial.invalidRecoverySource,
    );
    expect(
      decide(freshKeys: false),
      PrivacyOperationDenial.invalidRecoverySource,
    );
    expect(decide(), isNull);
  });
}
