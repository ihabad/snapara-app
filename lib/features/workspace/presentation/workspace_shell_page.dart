import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../capture/presentation/capture_tab_view.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../health/presentation/health_sync_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../mirror/presentation/mirror_controller.dart';
import '../../mirror/presentation/mirror_tab_view.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_tab_view.dart';
import '../../reports/presentation/reports_controller.dart';
import '../../reports/presentation/reports_tab_view.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/presentation/home_tab_view.dart';
import '../../timeline/presentation/journey_tab_view.dart';
import '../../timeline/presentation/today_controller.dart';
import '../domain/workspace_section.dart';
import 'snapara_tab_dock.dart';
import 'unlock_vault_view.dart';
import 'workspace_controller.dart';

class WorkspaceShellPage extends StatelessWidget {
  const WorkspaceShellPage({
    required this.currentTab,
    required this.workspace,
    this.auth,
    this.preferences,
    this.accountBoundary,
    this.journeys,
    this.today,
    this.lifestyle,
    this.progress,
    this.mirror,
    this.healthSync,
    this.capture,
    this.reports,
    this.backup,
    this.onSyncDomainData,
    this.onVerifyOnline,
    super.key,
  });

  final SnaparaTab currentTab;
  final WorkspaceController workspace;
  final AuthenticationController? auth;
  final PreferencesController? preferences;
  final AccountBoundaryController? accountBoundary;
  final JourneyController? journeys;
  final TodayController? today;
  final LifestyleController? lifestyle;
  final ProgressController? progress;
  final MirrorController? mirror;
  final HealthSyncController? healthSync;
  final ProductionCaptureController? capture;
  final ReportsController? reports;
  final VaultBackupController? backup;
  final VoidCallback? onSyncDomainData;
  final VoidCallback? onVerifyOnline;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    workspace.updateUnlockPrompt(
      title: s.vaultUnlockPromptTitle,
      subtitle: s.vaultUnlockPromptSubtitle,
    );
    final tabTitle = switch (currentTab) {
      SnaparaTab.home => s.navHome,
      SnaparaTab.mirror => s.navMirror,
      SnaparaTab.smartCamera => s.navSmartCamera,
      SnaparaTab.reports => s.navReports,
      SnaparaTab.journey => s.navJourney,
    };

    final hasReadyDomain =
        workspace.stage == WorkspaceStage.ready &&
        (workspace.overview?.localVaultReady ?? false) &&
        journeys != null &&
        today != null &&
        lifestyle != null &&
        progress != null &&
        preferences != null;
    final showTabHeading =
        currentTab != SnaparaTab.home &&
        (!hasReadyDomain ||
            (currentTab != SnaparaTab.mirror &&
                currentTab != SnaparaTab.smartCamera &&
                currentTab != SnaparaTab.reports &&
                currentTab != SnaparaTab.journey));

    final listenables = <Listenable>[
      workspace,
      ?auth,
      ?accountBoundary,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final isLocked = workspace.stage == WorkspaceStage.vaultLocked;
        final isOfflineActive =
            workspace.stage == WorkspaceStage.ready &&
            auth?.stage == AuthenticationStage.unavailable;
        return SnaparaScaffold(
          header: isLocked
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 12, 0),
                  child: SnaparaTopBar(
                    leading: const Padding(
                      padding: EdgeInsetsDirectional.only(end: 10),
                      child: SnaparaBrandMark(size: 28),
                    ),
                    title: s.showcaseBrand,
                    // Settings is accessed strictly from the top-right corner of Home.
                    trailing: currentTab == SnaparaTab.home
                        ? SnaparaIconButton(
                            label: s.settingsTitle,
                            icon: Icons.settings_outlined,
                            onPressed: () => context.push('/profile'),
                          )
                        : const SizedBox(width: SnaparaSpace.minTarget),
                  ),
                ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isOfflineActive) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: SnaparaSpace.sm),
                  child: SnaparaSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaSpace.md,
                      vertical: SnaparaSpace.xs,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.xs,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 16,
                              color: context.palette.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                s.workspaceOfflineActiveNotice,
                                style: context.metadata.copyWith(
                                  color: context.palette.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (onVerifyOnline != null)
                          TextButton(
                            onPressed: onVerifyOnline,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                SnaparaSpace.minTarget,
                                SnaparaSpace.minTarget,
                              ),
                            ),
                            child: Text(s.workspaceVerifyOnline),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (!isLocked && showTabHeading) ...[
                SnaparaHeading(tabTitle, page: true),
                const SizedBox(height: SnaparaSpace.lg),
              ] else if (!isLocked)
                const SizedBox(height: SnaparaSpace.sm),
              switch (workspace.stage) {
                WorkspaceStage.empty || WorkspaceStage.loading => SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                ),
                WorkspaceStage.vaultLocked => UnlockVaultView(
                  onUnlockBiometric: workspace.unlockVault,
                  unlockFailed: workspace.unlockAttemptFailed,
                  backup: backup,
                  onVaultRestored: onSyncDomainData,
                  onSignOut: auth?.signOut,
                ),
                WorkspaceStage.offlineExpired => SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.workspaceOfflineExpiredTitle,
                  message: s.workspaceOfflineExpiredBody,
                  action: SnaparaAction(
                    label: s.workspaceVerifyOnline,
                    icon: Icons.refresh_rounded,
                    onPressed: onVerifyOnline ?? workspace.retry,
                  ),
                ),
                WorkspaceStage.error => SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.workspaceErrorTitle,
                  message: s.workspaceErrorBody,
                  action: SnaparaAction(
                    label: s.labRetry,
                    onPressed: workspace.retry,
                  ),
                ),
                WorkspaceStage.ready => _buildReadyTab(
                  context,
                  workspace.overview!,
                ),
              },
            ],
          ),
          dock: isLocked ? null : SnaparaTabDock(selectedTab: currentTab),
        );
      },
    );
  }

  Widget _buildReadyTab(BuildContext context, WorkspaceOverview overview) {
    final isPro = accountBoundary?.summary?.plan.isPaid ?? false;
    final sync = onSyncDomainData ?? () {};
    final displayName =
        accountBoundary?.summary?.displayName ?? auth?.displayName;

    if (currentTab == SnaparaTab.home) {
      return HomeTabView(
        displayName: displayName,
        journeys: journeys,
        today: today,
        progress: progress,
        capture: capture,
        preferences:
            preferences ??
            PreferencesController(LocalMemoryPreferencesRepository()),
        isPro: isPro,
        onSyncAll: sync,
      );
    }

    final hasDomainLayer =
        overview.localVaultReady &&
        journeys != null &&
        today != null &&
        lifestyle != null &&
        progress != null &&
        preferences != null;
    if (!hasDomainLayer) {
      return _TabContent(tab: currentTab, overview: overview);
    }

    return switch (currentTab) {
      SnaparaTab.home => HomeTabView(
        displayName: displayName,
        journeys: journeys,
        today: today,
        progress: progress,
        capture: capture,
        preferences: preferences!,
        isPro: isPro,
        onSyncAll: sync,
      ),
      SnaparaTab.mirror => mirror == null
          ? ProgressTabView(
              journeys: journeys!,
              today: today!,
              progress: progress!,
              preferences: preferences!,
              onSyncAll: sync,
              isPro: isPro,
              capture: capture,
            )
          : MirrorTabView(
              mirror: mirror!,
              journeys: journeys!,
              today: today!,
              lifestyle: lifestyle!,
              progress: progress!,
              preferences: preferences!,
              onSyncAll: sync,
              isPro: isPro,
              capture: capture,
            ),
      SnaparaTab.smartCamera => capture == null
          ? _TabContent(tab: currentTab, overview: overview)
          : CaptureTabView(
              journeys: journeys!,
              capture: capture!,
              isPro: isPro,
              preferences: preferences,
              onSyncAll: sync,
            ),
      SnaparaTab.reports => reports == null || capture == null
          ? _TabContent(tab: currentTab, overview: overview)
          : ReportsTabView(
              journeys: journeys!,
              capture: capture!,
              reports: reports!,
              preferences: preferences!,
              healthSync: healthSync,
              isPro: isPro,
              onSyncAll: sync,
            ),
      SnaparaTab.journey => JourneyTabView(
        journeys: journeys!,
        today: today!,
        lifestyle: lifestyle!,
        progress: progress!,
        preferences: preferences!,
        isPro: isPro,
        onSyncAll: sync,
        capture: capture,
      ),
    };
  }
}

class _TabContent extends StatelessWidget {
  const _TabContent({required this.tab, required this.overview});

  final SnaparaTab tab;
  final WorkspaceOverview overview;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final (title, body) = switch (tab) {
      SnaparaTab.home => (s.homeJourneyEmptyTitle, s.homeJourneyEmptyBody),
      SnaparaTab.mirror => (s.progressEmptyTitle, s.progressEmptyBody),
      SnaparaTab.smartCamera => (s.captureReadyTitle, s.captureReadyBody),
      SnaparaTab.reports => (s.reportsEmptyTitle, s.reportsEmptyBody),
      SnaparaTab.journey => (s.todayEmptyTitle, s.todayEmptyBody),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaState(
          kind: SnaparaStateKind.empty,
          title: title,
          message: body,
          action: tab == SnaparaTab.smartCamera
              ? null
              : SnaparaAction(
                  label: s.navSmartCamera,
                  icon: Icons.camera_alt_rounded,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () => context.go(SnaparaTab.smartCamera.path),
                ),
        ),
        const SizedBox(height: SnaparaSpace.md),
        SnaparaStatus(
          s.privacyGuaranteeBody,
          icon: Icons.lock_outline_rounded,
        ),
      ],
    );
  }
}
