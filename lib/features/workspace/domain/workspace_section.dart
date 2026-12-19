enum SnaparaTab {
  home('/home'),
  mirror('/mirror'),
  smartCamera('/capture'),
  reports('/reports'),
  journey('/journey');

  const SnaparaTab(this.path);
  final String path;
}

enum WorkspaceStage { empty, loading, ready, vaultLocked, offlineExpired, error }

final class WorkspaceOverview {
  const WorkspaceOverview({
    required this.uid,
    required this.localVaultReady,
    required this.journeyCount,
    required this.photoCount,
    required this.timelineEntryCount,
  });

  final String uid;
  final bool localVaultReady;
  final int journeyCount;
  final int photoCount;
  final int timelineEntryCount;

  bool get isEmpty =>
      journeyCount == 0 && photoCount == 0 && timelineEntryCount == 0;
}
