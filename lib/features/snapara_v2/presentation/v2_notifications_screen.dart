import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 55 — Snapara 2.0 Notifications.
///
/// Header `<- Notifications` + `Gentle reminders, never pressure.`, 5 toggles,
/// `Quiet hours` (`Start: 22:00`, `End: 07:00`), `Reminder style` (`Gentle`,
/// `Standard`, `Minimal`), `Missed captures are never failures.`, `Preview
/// reminder`, and confirmed 5-tab bottom shell with `Me` active.
class V2NotificationsScreen extends StatefulWidget {
  const V2NotificationsScreen({super.key});

  @override
  State<V2NotificationsScreen> createState() => _V2NotificationsScreenState();
}

class _V2NotificationsScreenState extends State<V2NotificationsScreen> {
  bool _captureReminders = true;
  bool _chapterCheckIn = true;
  bool _weeklyReflection = true;
  bool _filmReady = true;
  bool _productUpdates = false;
  int _styleIndex = 0; // 0: Gentle, 1: Standard, 2: Minimal

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final styles = [
      s.v2NotifGentle,
      s.v2NotifStandard,
      s.v2FilmStyleMinimal,
    ];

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
                  child: Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.privacySettings);
                          }
                        },
                      ),
                      const SizedBox(width: SnaparaV2Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.v2MeNotifications,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              s.v2NotifSubtitle,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              _NotifSwitchRow(
                                label: s.v2NotifCaptureReminders,
                                value: _captureReminders,
                                onChanged: (v) =>
                                    setState(() => _captureReminders = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NotifSwitchRow(
                                label: s.v2NotifChapterCheckIn,
                                value: _chapterCheckIn,
                                onChanged: (v) =>
                                    setState(() => _chapterCheckIn = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NotifSwitchRow(
                                label: s.v2WeeklyReflectionTitle,
                                value: _weeklyReflection,
                                onChanged: (v) =>
                                    setState(() => _weeklyReflection = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NotifSwitchRow(
                                label: s.v2NotifFilmReady,
                                value: _filmReady,
                                onChanged: (v) =>
                                    setState(() => _filmReady = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NotifSwitchRow(
                                label: s.v2NotifProductUpdates,
                                value: _productUpdates,
                                onChanged: (v) =>
                                    setState(() => _productUpdates = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2NotifQuietHours,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              _QuietRow(label: s.v2NotifStart, time: '22:00'),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _QuietRow(label: s.v2NotifEnd, time: '07:00'),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2NotifReminderStyle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            for (var i = 0; i < styles.length; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _styleIndex = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == _styleIndex
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.surfaceElevated,
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                    child: Text(
                                      styles[i],
                                      style: TextStyle(
                                        color: i == _styleIndex
                                            ? SnaparaV2Colors.onLime
                                            : SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < styles.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2NotifMissedNeverFailure,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () =>
                                context.go(SnaparaV2Routes.helpSupport),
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
                            child: Text(
                              s.v2NotifPreviewReminder,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _NotifBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotifSwitchRow extends StatelessWidget {
  const _NotifSwitchRow({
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

class _QuietRow extends StatelessWidget {
  const _QuietRow({
    required this.label,
    required this.time,
  });

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          time,
          style: const TextStyle(
            color: SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _NotifBottomNav extends StatelessWidget {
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
