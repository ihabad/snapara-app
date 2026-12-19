import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/health_sync.dart';
import 'health_sync_controller.dart';
import 'health_sync_page.dart';

/// Screen 32 — Health Data Permissions.
/// Displays granted vs. unavailable categories, triggers native permission
/// authorization requests, and opens native OS Health Connect / Apple Health
/// settings for revocation.
class HealthPermissionsPage extends StatefulWidget {
  const HealthPermissionsPage({required this.controller, super.key});

  final HealthSyncController controller;

  @override
  State<HealthPermissionsPage> createState() => _HealthPermissionsPageState();
}

class _HealthPermissionsPageState extends State<HealthPermissionsPage> {
  final Set<HealthDataCategory> _selected = {
    HealthDataCategory.steps,
    HealthDataCategory.activity,
    HealthDataCategory.sleep,
    HealthDataCategory.weight,
  };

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
      context.go('/profile/health-sync');
    }
  }

  Future<void> _openSystemSettings() async {
    final s = AppLocalizations.of(context);
    final opened = await widget.controller.openNativePermissions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          opened
              ? s.healthSettingsOpenedNotice
              : s.healthSettingsUnavailableNotice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final snap = widget.controller.snapshot;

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
                  title: s.healthPermissionsTitle,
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
              SnaparaHeading(s.healthPermissionsTitle, page: true),
              const SizedBox(height: SnaparaSpace.xs),
              Text(s.healthPermissionsSubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.lg),

              Material(
                color: palette.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: SnaparaShape.card,
                  side: BorderSide(color: context.hairlineColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < HealthDataCategory.values.length; i++) ...[
                      if (i > 0) const SnaparaDivider(indent: SnaparaSpace.lg),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SnaparaSpace.lg,
                        ),
                        child: SnaparaSwitchRow(
                          label: localizedHealthCategoryLabel(
                            s,
                            HealthDataCategory.values[i],
                          ),
                          subtitle: localizedHealthPermissionLabel(
                            s,
                            snap.permissions[HealthDataCategory.values[i]] ??
                                HealthPermissionStatus.unavailable,
                          ),
                          value: _selected.contains(
                            HealthDataCategory.values[i],
                          ),
                          onChanged: (enabled) {
                            setState(() {
                              final cat = HealthDataCategory.values[i];
                              if (enabled) {
                                _selected.add(cat);
                              } else {
                                _selected.remove(cat);
                              }
                            });
                          },
                        ),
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
              if (snap.status == HealthConnectionStatus.unavailable) ...[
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
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaAction(
                label: s.healthRequestPermissionsAction,
                icon: Icons.verified_user_outlined,
                onPressed: widget.controller.busy || _selected.isEmpty
                    ? null
                    : () => widget.controller.requestPermissions(
                        Set<HealthDataCategory>.unmodifiable(_selected),
                      ),
              ),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaAction(
                label: s.healthOpenSystemSettingsAction,
                icon: Icons.settings_outlined,
                kind: SnaparaActionStyle.secondary,
                outlined: true,
                onPressed: _openSystemSettings,
              ),
            ],
          ),
        );
      },
    );
  }
}
