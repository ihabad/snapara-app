import '../domain/workspace_section.dart';

abstract interface class WorkspaceRepository {
  Future<WorkspaceOverview> loadOverview(String uid);
}

/// Step 2 local workspace adapter prior to Step 3 SQLCipher domain tables.
/// Always reports an honest uninitialized/empty vault rather than fake records.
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
