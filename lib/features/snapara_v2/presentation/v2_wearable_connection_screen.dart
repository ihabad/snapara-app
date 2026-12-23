import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 47 — Snapara 2.0 Wearable Connection.
///
/// Header `<-`, `Connect wearable`, status card (`Supported wearable` · `Not
/// connected`), 3-step guide, `Permissions` toggles (`Activity`, `Sleep`,
/// `Heart rate`), explicit read-only notice (`Read only. Disconnect
/// anytime.`), lime `Start connection ->`, `Connect later`, and confirmed
/// 5-tab bottom shell.
class V2WearableConnectionScreen extends StatefulWidget {
  const V2WearableConnectionScreen({super.key});

  @override
  State<V2WearableConnectionScreen> createState() =>
      _V2WearableConnectionScreenState();
}

class _V2WearableConnectionScreenState
    extends State<V2WearableConnectionScreen> {
  bool _activity = true;
  bool _sleep = true;
  bool _heartRate = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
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
                    0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SnaparaV2CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaV2Routes.fitnessDashboard);
                        }
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.v2WearableTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2WearableSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.watch_outlined,
                                color: SnaparaV2Colors.textPrimary,
                                size: 22,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Text(
                                  s.v2ConnectHealthWearableTitle,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                s.v2ConnectHealthNotConnected,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2WearableStep1,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Text(
                                s.v2WearableStep2,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Text(
                                s.v2WearableStep3,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2HealthDetailPermissions,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              _WearableSwitchRow(
                                label: s.v2ConnectHealthActivity,
                                value: _activity,
                                onChanged: (v) => setState(() => _activity = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _WearableSwitchRow(
                                label: s.v2ConnectHealthSleep,
                                value: _sleep,
                                onChanged: (v) => setState(() => _sleep = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _WearableSwitchRow(
                                label: s.v2ConnectHealthHeartRate,
                                value: _heartRate,
                                onChanged: (v) =>
                                    setState(() => _heartRate = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2ConnectHealthSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2WearableStartConnection,
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.offlineSync),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () =>
                              context.go(SnaparaV2Routes.offlineSync),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2WearableConnectLater),
                        ),
                      ],
                    ),
                  ),
                ),
                _WearableBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WearableSwitchRow extends StatelessWidget {
  const _WearableSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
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
    );
  }
}

class _WearableBottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        border: Border(top: BorderSide(color: SnaparaV2Colors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: SnaparaV2Space.sm,
        horizontal: SnaparaV2Space.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in SnaparaV2Tab.values)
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
    );
  }
}
