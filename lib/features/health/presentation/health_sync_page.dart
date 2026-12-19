import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/health_sync.dart';
import 'health_sync_controller.dart';

String localizedHealthServiceName(
  AppLocalizations s,
  HealthPlatformService service,
) => switch (service) {
  HealthPlatformService.appleHealth => s.healthServiceAppleHealth,
  HealthPlatformService.healthConnect => s.healthServiceHealthConnect,
  HealthPlatformService.unavailable => s.healthServiceUnavailable,
};

String localizedHealthCategoryLabel(
  AppLocalizations s,
  HealthDataCategory category,
) => switch (category) {
  HealthDataCategory.steps => s.healthCategorySteps,
  HealthDataCategory.activity => s.healthCategoryActivity,
  HealthDataCategory.sleep => s.healthCategorySleep,
  HealthDataCategory.weight => s.healthCategoryWeight,
};

IconData healthCategoryIcon(HealthDataCategory category) => switch (category) {
  HealthDataCategory.steps => Icons.directions_walk_rounded,
  HealthDataCategory.activity => Icons.fitness_center_outlined,
  HealthDataCategory.sleep => Icons.bedtime_outlined,
  HealthDataCategory.weight => Icons.monitor_weight_outlined,
};

String localizedHealthPermissionLabel(
  AppLocalizations s,
  HealthPermissionStatus status,
) => switch (status) {
  HealthPermissionStatus.granted => s.healthPermGranted,
  HealthPermissionStatus.denied => s.healthPermDenied,
  HealthPermissionStatus.notRequested => s.healthPermNotRequested,
  HealthPermissionStatus.unavailable => s.healthPermUnavailable,
};

/// Screen 31 — Health Sync.
/// Optional Apple Health (iOS) / Health Connect (Android) integration (never
/// Google Fit). Manual tracking remains 100% available without connecting.
class HealthSyncPage extends StatefulWidget {
  const HealthSyncPage({required this.controller, super.key});

  final HealthSyncController controller;

  @override
  State<HealthSyncPage> createState() => _HealthSyncPageState();
}

class _HealthSyncPageState extends State<HealthSyncPage> {
  @override
  void initState() {
    super.initState();
    if (!widget.controller.loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.controller.loaded) {
          unawaited(widget.controller.refresh());
        }
      });
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final snap = widget.controller.snapshot;
        final serviceName = localizedHealthServiceName(s, snap.service);
        final statusText = switch (snap.status) {
          HealthConnectionStatus.connected => s.healthStatusConnected,
          HealthConnectionStatus.disconnected => s.healthStatusDisconnected,
          HealthConnectionStatus.unavailable => s.healthStatusUnavailable,
        };
        final isConnected = snap.status == HealthConnectionStatus.connected;
        final isUnavailable = snap.status == HealthConnectionStatus.unavailable;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: SnaparaIconButton(
                    label: s.showcaseBack,
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: _back,
                  ),
                  title: s.healthSyncTitle,
                  centerTitle: true,
                  trailing: const SizedBox(width: SnaparaSpace.minTarget),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaHeading(s.healthSyncTitle, page: true),
              const SizedBox(height: SnaparaSpace.xs),
              Text(s.healthSyncSubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.lg),

              // Connection Status Card
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.card,
                  border: Border.all(color: context.hairlineColor),
                  boxShadow: context.subtleCardShadow,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SnaparaSpace.sm,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: palette.surfaceContainerHigh,
                                  borderRadius: SnaparaShape.control,
                                ),
                                child: Icon(
                                  Icons.favorite_border_rounded,
                                  size: 20,
                                  color: isConnected
                                      ? context.accentInk
                                      : palette.onSurface,
                                ),
                              ),
                              const SizedBox(width: SnaparaSpace.md),
                              Flexible(
                                child: Text(
                                  serviceName,
                                  style: context.sectionTitle,
                                ),
                              ),
                            ],
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: isConnected
                                  ? AppTheme.brandAccent
                                  : palette.surfaceContainerHigh,
                              borderRadius: SnaparaShape.pill,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Text(
                                statusText,
                                style: context.metadata.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isConnected
                                      ? AppTheme.pureBlack
                                      : palette.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(s.healthNoGoogleFitNote, style: context.secondaryText),
                      const SizedBox(height: SnaparaSpace.xs),
                      Text(
                        s.healthManualTrackingNote,
                        style: context.metadata.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      if (isUnavailable) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.surfaceContainer,
                            borderRadius: SnaparaShape.control,
                            border: Border.all(color: context.hairlineColor),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(SnaparaSpace.md),
                            child: Text(
                              s.healthSdkUnavailableNotice,
                              style: context.secondaryText,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      if (!isConnected)
                        SnaparaAction(
                          label: s.healthConnectAction,
                          icon: Icons.link_rounded,
                          onPressed: widget.controller.busy
                              ? null
                              : () => widget.controller.connect(
                                  HealthDataCategory.values.toSet(),
                                ),
                        ),
                      if (!isConnected) const SizedBox(height: SnaparaSpace.sm),
                      SnaparaAction(
                        label: s.healthManagePermissionsAction,
                        icon: Icons.tune_rounded,
                        kind: isConnected
                            ? SnaparaActionStyle.primary
                            : SnaparaActionStyle.secondary,
                        outlined: !isConnected,
                        onPressed: () =>
                            context.push('/profile/health-sync/permissions'),
                      ),
                      if (isConnected) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        SnaparaAction(
                          label: s.healthDisconnectAction,
                          icon: Icons.link_off_rounded,
                          kind: SnaparaActionStyle.secondary,
                          outlined: true,
                          onPressed: widget.controller.busy
                              ? null
                              : widget.controller.disconnect,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),

              Text(s.healthCategoriesHeading, style: context.sectionTitle),
              const SizedBox(height: SnaparaSpace.sm),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.card,
                  border: Border.all(color: context.hairlineColor),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < HealthDataCategory.values.length; i++) ...[
                      if (i > 0) const SnaparaDivider(indent: SnaparaSpace.lg),
                      _HealthCategoryStatusRow(
                        category: HealthDataCategory.values[i],
                        status:
                            snap.permissions[HealthDataCategory.values[i]] ??
                            HealthPermissionStatus.unavailable,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Text(
                s.healthMissingVsZeroNote,
                style: context.metadata.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HealthCategoryStatusRow extends StatelessWidget {
  const _HealthCategoryStatusRow({
    required this.category,
    required this.status,
  });

  final HealthDataCategory category;
  final HealthPermissionStatus status;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final granted = status == HealthPermissionStatus.granted;

    final statusBadge = DecoratedBox(
      decoration: BoxDecoration(
        color: granted ? AppTheme.brandAccent : palette.surfaceContainerHigh,
        borderRadius: SnaparaShape.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          localizedHealthPermissionLabel(s, status),
          style: context.metadata.copyWith(
            fontWeight: FontWeight.w600,
            color: granted ? AppTheme.pureBlack : palette.onSurface,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SnaparaSpace.lg,
        vertical: SnaparaSpace.md,
      ),
      child: context.expandedText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      healthCategoryIcon(category),
                      size: 20,
                      color: granted
                          ? context.accentInk
                          : palette.onSurfaceVariant,
                    ),
                    const SizedBox(width: SnaparaSpace.md),
                    Expanded(
                      child: Text(
                        localizedHealthCategoryLabel(s, category),
                        style: context.readingText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.xs),
                statusBadge,
              ],
            )
          : Row(
              children: [
                Icon(
                  healthCategoryIcon(category),
                  size: 20,
                  color: granted ? context.accentInk : palette.onSurfaceVariant,
                ),
                const SizedBox(width: SnaparaSpace.md),
                Expanded(
                  child: Text(
                    localizedHealthCategoryLabel(s, category),
                    style: context.readingText,
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                statusBadge,
              ],
            ),
    );
  }
}
