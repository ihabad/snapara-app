import '../../private_storage/presentation/private_vault_session_controller.dart';
import '../domain/workspace_section.dart';

abstract interface class WorkspaceRepository {
  Future<WorkspaceOverview> loadOverview(String uid);
}

/// Real encrypted SQLCipher workspace adapter backed by [PrivateVaultSessionController].
final class VaultWorkspaceRepository implements WorkspaceRepository {
  VaultWorkspaceRepository({
    required this.session,
    required this.isOnlineVerified,
    this.requireBiometricUnlock,
  });

  final PrivateVaultSessionController session;
  final bool Function() isOnlineVerified;
  final bool Function()? requireBiometricUnlock;

  String promptTitle = 'Unlock Snapara private vault';
  String promptSubtitle =
      'Verify your device lock or biometrics to view private records';

  void setUnlockPrompt({required String title, required String subtitle}) {
    if (title.isNotEmpty) promptTitle = title;
    if (subtitle.isNotEmpty) promptSubtitle = subtitle;
  }

  @override
  Future<WorkspaceOverview> loadOverview(String uid) =>
      _load(uid, interactiveUnlock: false);

  Future<WorkspaceOverview> unlockOverview(String uid) =>
      _load(uid, interactiveUnlock: true);

  Future<WorkspaceOverview> _load(
    String uid, {
    required bool interactiveUnlock,
  }) async {
    final counts = await session.openAndLoadOverview(
      uid: uid,
      isOnlineVerified: isOnlineVerified(),
      interactiveUnlock: interactiveUnlock,
      promptTitle: promptTitle,
      promptSubtitle: promptSubtitle,
      requireBiometricUnlock: requireBiometricUnlock?.call() ?? true,
    );
    return WorkspaceOverview(
      uid: uid,
      localVaultReady: true,
      journeyCount: counts.journeyCount,
      photoCount: counts.photoCount,
      timelineEntryCount: counts.timelineEntryCount,
    );
  }
}

/// Deterministic fallback adapter for isolated UI/routing tests that do not
/// configure a native encrypted vault gateway.
final class PendingLocalVaultWorkspaceRepository
    implements WorkspaceRepository {
  const PendingLocalVaultWorkspaceRepository();

  @override
  Future<WorkspaceOverview> loadOverview(String uid) async => WorkspaceOverview(
    uid: uid,
    localVaultReady: false,
    journeyCount: 0,
    photoCount: 0,
    timelineEntryCount: 0,
  );
}
