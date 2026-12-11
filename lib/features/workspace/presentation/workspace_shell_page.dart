import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_navigation.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/workspace_section.dart';
import 'workspace_controller.dart';

class WorkspaceShellPage extends StatelessWidget {
  const WorkspaceShellPage({
    required this.currentTab,
    required this.workspace,
    this.onVerifyOnline,
    super.key,
  });

  final SnaparaTab currentTab;
  final WorkspaceController workspace;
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

    return SnaparaScaffold(
      header: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 12, 0),
        child: SnaparaTopBar(
          title: s.showcaseBrand,
          trailing: SnaparaIconButton(
            label: s.showcaseProfile,
            icon: Icons.person_outline_rounded,
            onPressed: () => context.push('/profile'),
          ),
        ),
      ),
      content: ListenableBuilder(
        listenable: workspace,
        builder: (context, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(tabTitle, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              switch (workspace.stage) {
                WorkspaceStage.empty || WorkspaceStage.loading => SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                ),
                WorkspaceStage.vaultLocked => SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.workspaceVaultLockedTitle,
                  message: s.workspaceVaultLockedBody,
                  action: SnaparaAction(
                    label: s.workspaceVaultUnlock,
                    icon: Icons.lock_open_rounded,
                    onPressed: workspace.unlockVault,
                  ),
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
                WorkspaceStage.ready => _TabContent(
                  tab: currentTab,
                  overview: workspace.overview!,
                ),
              },
            ],
          );
        },
      ),
      dock: SnaparaNavigation(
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
