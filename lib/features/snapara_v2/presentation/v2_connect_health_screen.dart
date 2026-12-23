import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 10 — Snapara 2.0 Connect Health.
///
/// Read-only health connection onboarding screen (`Apple Health` + permission
/// toggles for `Activity`, `Sleep`, `Weight`, secondary `Supported wearable`
/// row, `Connect Apple Health` CTA, and `Not now`).
class V2ConnectHealthScreen extends StatefulWidget {
  const V2ConnectHealthScreen({
    this.onConnect,
    this.onSkip,
    super.key,
  });

  final VoidCallback? onConnect;
  final VoidCallback? onSkip;

  @override
  State<V2ConnectHealthScreen> createState() => _V2ConnectHealthScreenState();
}

class _V2ConnectHealthScreenState extends State<V2ConnectHealthScreen> {
  bool _activity = true;
  bool _sleep = true;
  bool _weight = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(
        progress: 0.78,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(SnaparaV2Routes.importReview);
          }
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2ConnectHealthTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2ConnectHealthSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.obsidian,
                        borderRadius: SnaparaV2Radius.control,
                        border: Border.all(
                          color: SnaparaV2Colors.lime.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.favorite_outline_rounded,
                        color: SnaparaV2Colors.lime,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: SnaparaV2Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.v2ConnectHealthAppleHealth,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            s.v2ConnectHealthMetricsSummary,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.surfaceElevated,
                        borderRadius: SnaparaV2Radius.pill,
                        border: Border.all(color: SnaparaV2Colors.hairline),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          s.v2ConnectHealthNotConnected,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.md),
                const Divider(height: 1, color: SnaparaV2Colors.hairline),
                _HealthToggleRow(
                  icon: Icons.bar_chart_rounded,
                  label: s.v2ConnectHealthActivity,
                  value: _activity,
                  onChanged: (v) => setState(() => _activity = v),
                ),
                const Divider(height: 1, color: SnaparaV2Colors.hairline),
                _HealthToggleRow(
                  icon: Icons.nightlight_outlined,
                  label: s.v2ConnectHealthSleep,
                  value: _sleep,
                  onChanged: (v) => setState(() => _sleep = v),
                ),
                const Divider(height: 1, color: SnaparaV2Colors.hairline),
                _HealthToggleRow(
                  icon: Icons.monitor_weight_outlined,
                  label: s.v2ConnectHealthWeight,
                  value: _weight,
                  onChanged: (v) => setState(() => _weight = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md + 2,
              vertical: SnaparaV2Space.md,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.watch_outlined,
                  size: 20,
                  color: SnaparaV2Colors.textSecondary,
                ),
                const SizedBox(width: SnaparaV2Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.v2ConnectHealthWearableTitle,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        s.v2ConnectHealthWearableSubtitle,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: SnaparaV2Colors.textMuted,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2ConnectHealthAction,
            onPressed:
                widget.onConnect ??
                () => context.go(SnaparaV2Routes.healthDetail),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed:
                widget.onSkip ??
                () => context.go(SnaparaV2Routes.baselineSetup),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2ConnectHealthNotNow),
          ),
        ],
      ),
    );
  }
}

class _HealthToggleRow extends StatelessWidget {
  const _HealthToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SnaparaV2Space.xs + 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SnaparaV2Colors.limeSoft),
          const SizedBox(width: SnaparaV2Space.md),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: SnaparaV2Colors.lime,
            activeThumbColor: SnaparaV2Colors.onLime,
            inactiveTrackColor: SnaparaV2Colors.surfaceElevated,
          ),
        ],
      ),
    );
  }
}
