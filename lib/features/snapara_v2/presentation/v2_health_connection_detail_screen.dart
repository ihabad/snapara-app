import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 11 — Snapara 2.0 Health Connection Detail.
///
/// Shows connected read-only status (`Last sync: Today 09:12`), `Permissions`
/// toggles (`Activity`, `Sleep`, `Weight`, `Heart rate`), `Source priority`
/// rows, explicit read-only guarantee, `Sync now` / `Disconnect` actions, and
/// the confirmed 5-tab bottom shell (`Mirror`, `Capture`, `Chapters`,
/// `Intelligence`, `Me`).
class V2HealthConnectionDetailScreen extends StatefulWidget {
  const V2HealthConnectionDetailScreen({
    this.lastSyncTime = 'Today 09:12',
    super.key,
  });

  final String lastSyncTime;

  @override
  State<V2HealthConnectionDetailScreen> createState() =>
      _V2HealthConnectionDetailScreenState();
}

class _V2HealthConnectionDetailScreenState
    extends State<V2HealthConnectionDetailScreen> {
  bool _connected = true;
  bool _activity = true;
  bool _sleep = true;
  bool _weight = true;
  bool _heartRate = false;
  bool _weightManualPriority = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final tabs = SnaparaV2Tab.values;

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                  ),
                  child: Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.connectHealth);
                          }
                        },
                      ),
                      const SizedBox(width: SnaparaV2Space.md),
                      Text(
                        s.v2ConnectHealthAppleHealth,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaV2Space.gutter,
                      vertical: SnaparaV2Space.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: SnaparaV2Colors.obsidian,
                                  borderRadius: SnaparaV2Radius.control,
                                  border: Border.all(
                                    color: SnaparaV2Colors.lime.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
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
                                      _connected
                                          ? s.v2HealthDetailConnected
                                          : s.v2ConnectHealthNotConnected,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.v2HealthDetailReadOnly,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      s.v2HealthDetailLastSync(
                                        widget.lastSyncTime,
                                      ),
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                _connected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: _connected
                                    ? SnaparaV2Colors.lime
                                    : SnaparaV2Colors.textMuted,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2HealthDetailPermissions,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md + 2,
                            vertical: SnaparaV2Space.xs,
                          ),
                          child: Column(
                            children: [
                              _DetailToggleRow(
                                icon: Icons.directions_run_rounded,
                                label: s.v2ConnectHealthActivity,
                                value: _activity,
                                onChanged: (v) => setState(() => _activity = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _DetailToggleRow(
                                icon: Icons.nightlight_outlined,
                                label: s.v2ConnectHealthSleep,
                                value: _sleep,
                                onChanged: (v) => setState(() => _sleep = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _DetailToggleRow(
                                icon: Icons.monitor_weight_outlined,
                                label: s.v2ConnectHealthWeight,
                                value: _weight,
                                onChanged: (v) => setState(() => _weight = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _DetailToggleRow(
                                icon: Icons.favorite_outline_rounded,
                                label: s.v2ConnectHealthHeartRate,
                                value: _heartRate,
                                onChanged: (v) =>
                                    setState(() => _heartRate = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2HealthDetailSourcePriority,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _PriorityRow(
                                icon: Icons.directions_run_rounded,
                                label: s.v2ConnectHealthActivity,
                                sourceLabel: s.v2ConnectHealthAppleHealth,
                                onTap: () {},
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _PriorityRow(
                                icon: Icons.monitor_weight_outlined,
                                label: s.v2ConnectHealthWeight,
                                sourceLabel: _weightManualPriority
                                    ? s.v2HealthDetailManualEntry
                                    : s.v2ConnectHealthAppleHealth,
                                onTap: () => setState(
                                  () => _weightManualPriority =
                                      !_weightManualPriority,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            const Icon(
                              Icons.shield_outlined,
                              size: 14,
                              color: SnaparaV2Colors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.v2HealthDetailReadOnlyNote,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              SnaparaV2Routes.baselineSetup,
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: SnaparaV2Colors.surfaceElevated,
                              foregroundColor: SnaparaV2Colors.textPrimary,
                              side: const BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: SnaparaV2Radius.control,
                              ),
                            ),
                            icon: const Icon(Icons.sync_rounded, size: 17),
                            label: Text(s.v2HealthDetailSyncNow),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SizedBox(
                          height: 42,
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _connected = !_connected),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: SnaparaV2Colors.error,
                              side: BorderSide(
                                color: SnaparaV2Colors.error.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: SnaparaV2Radius.control,
                              ),
                            ),
                            child: Text(s.v2HealthDetailDisconnect),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: SnaparaV2Colors.obsidian,
                    border: Border(
                      top: BorderSide(color: SnaparaV2Colors.hairline),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: SnaparaV2Space.sm,
                    horizontal: SnaparaV2Space.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final tab in tabs)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tab.icon,
                              size: 20,
                              color: tab == SnaparaV2Tab.me
                                  ? SnaparaV2Colors.lime
                                  : SnaparaV2Colors.textMuted,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tab.label(s),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: tab == SnaparaV2Tab.me
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: tab == SnaparaV2Tab.me
                                    ? SnaparaV2Colors.lime
                                    : SnaparaV2Colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailToggleRow extends StatelessWidget {
  const _DetailToggleRow({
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 17, color: SnaparaV2Colors.limeSoft),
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

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    required this.icon,
    required this.label,
    required this.sourceLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String sourceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.md + 2,
          vertical: SnaparaV2Space.md,
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: SnaparaV2Colors.limeSoft),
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
            Text(
              sourceLabel,
              style: const TextStyle(
                color: SnaparaV2Colors.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: SnaparaV2Colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
