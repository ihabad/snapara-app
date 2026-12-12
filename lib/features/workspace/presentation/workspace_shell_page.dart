import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_navigation.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/domain/account_boundary.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../capture/presentation/capture_tab_view.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../lifestyle/presentation/lifestyle_tab_view.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_tab_view.dart';
import '../../reports/presentation/reports_controller.dart';
import '../../reports/presentation/reports_tab_view.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/presentation/today_controller.dart';
import '../../timeline/presentation/today_tab_view.dart';
import '../domain/workspace_section.dart';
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
      SnaparaTab.today => s.showcaseTodayTitle,
      SnaparaTab.progress => s.showcaseProgress,
      SnaparaTab.capture => s.showcaseCamera,
      SnaparaTab.lifestyle => s.showcaseLifestyle,
      SnaparaTab.reports => s.showcaseStudio,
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
        !hasReadyDomain ||
        (currentTab != SnaparaTab.today &&
            currentTab != SnaparaTab.progress &&
            currentTab != SnaparaTab.capture &&
            currentTab != SnaparaTab.reports);

    return ListenableBuilder(
      listenable: auth == null
          ? workspace
          : Listenable.merge([workspace, auth!]),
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
                    trailing: SnaparaIconButton(
                      label: s.showcaseProfile,
                      icon: Icons.person_outline_rounded,
                      onPressed: () => context.push('/profile'),
                    ),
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
                WorkspaceStage.ready => _buildReadyTab(context, workspace.overview!),
              },
            ],
          ),
          dock: isLocked
              ? null
              : SnaparaNavigation(
                  menuLabel: s.showcaseDestinations,
                  closeLabel: s.showcaseClose,
                  selectedIndex: currentTab.index,
                  prominentIndex: SnaparaTab.capture.index,
                  destinations: [
                    SnaparaDestination(
                      s.showcaseToday,
                      Icons.today_rounded,
                      () => context.go(SnaparaTab.today.path),
                    ),
                    SnaparaDestination(
                      s.showcaseProgress,
                      Icons.insights_rounded,
                      () => context.go(SnaparaTab.progress.path),
                    ),
                    SnaparaDestination(
                      s.showcaseCapture,
                      Icons.camera_alt_outlined,
                      () => context.go(SnaparaTab.capture.path),
                    ),
                    SnaparaDestination(
                      s.showcaseLifestyle,
                      Icons.favorite_border_rounded,
                      () => context.go(SnaparaTab.lifestyle.path),
                    ),
                    SnaparaDestination(
                      s.showcaseReports,
                      Icons.insert_chart_outlined_rounded,
                      () => context.go(SnaparaTab.reports.path),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildReadyTab(BuildContext context, WorkspaceOverview overview) {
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
    final isPro = accountBoundary?.summary?.plan == PlanTier.pro;
    final sync = onSyncDomainData ?? () {};

    return switch (currentTab) {
      SnaparaTab.today => TodayTabView(
        journeys: journeys!,
        today: today!,
        lifestyle: lifestyle!,
        progress: progress!,
        preferences: preferences!,
        isPro: isPro,
        onSyncAll: sync,
        capture: capture,
      ),
      SnaparaTab.lifestyle => LifestyleTabView(
        journeys: journeys!,
        today: today!,
        lifestyle: lifestyle!,
        onSyncAll: sync,
        isPro: isPro,
        preferences: preferences,
      ),
      SnaparaTab.progress => ProgressTabView(
        journeys: journeys!,
        today: today!,
        progress: progress!,
        preferences: preferences!,
        onSyncAll: sync,
        isPro: isPro,
        capture: capture,
      ),
      SnaparaTab.capture => capture == null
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
              isPro: isPro,
              onSyncAll: sync,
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
      SnaparaTab.today => (s.todayEmptyTitle, s.todayEmptyBody),
      SnaparaTab.progress => (s.progressEmptyTitle, s.progressEmptyBody),
      SnaparaTab.capture => (s.captureReadyTitle, s.captureReadyBody),
      SnaparaTab.lifestyle => (s.lifestyleEmptyTitle, s.lifestyleEmptyBody),
      SnaparaTab.reports => (s.reportsEmptyTitle, s.reportsEmptyBody),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaState(
          kind: SnaparaStateKind.empty,
          title: title,
          message: body,
          action: tab == SnaparaTab.capture
              ? null
              : SnaparaAction(
                  label: s.showcaseCapture,
                  icon: Icons.camera_alt_outlined,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () => context.go(SnaparaTab.capture.path),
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
