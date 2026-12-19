import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import 'preferences_controller.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late bool _dailyCheckIn = widget.preferences.dailyCheckInEnabled;
  late TimeOfDay _reminderTime = TimeOfDay(
    hour: widget.preferences.dailyCheckInHour,
    minute: widget.preferences.dailyCheckInMinute,
  );
  late bool _backupReminder = widget.preferences.backupReminderEnabled;
  late bool _progressPhoto = widget.preferences.progressPhotoReminderEnabled;
  late bool _dailyHabit = widget.preferences.dailyHabitReminderEnabled;
  late bool _nutrition = widget.preferences.nutritionReminderEnabled;
  late bool _water = widget.preferences.waterReminderEnabled;
  late bool _weeklyProgress = widget.preferences.weeklyProgressEnabled;
  late bool _monthlyRecap = widget.preferences.monthlyRecapReminderEnabled;
  late bool _milestoneAlerts = widget.preferences.milestoneAlertsEnabled;
  late bool _securityNotifications =
      widget.preferences.securityNotificationsEnabled;
  bool _saving = false;
  bool _savedBanner = false;

  Future<void> _saveSettings() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _savedBanner = false;
    });
    await widget.preferences.saveNotificationSettings(
      dailyCheckInEnabled: _dailyCheckIn,
      dailyCheckInHour: _reminderTime.hour,
      dailyCheckInMinute: _reminderTime.minute,
      backupReminderEnabled: _backupReminder,
      weeklyProgressEnabled: _weeklyProgress,
      milestoneAlertsEnabled: _milestoneAlerts,
      securityNotificationsEnabled: _securityNotifications,
      progressPhotoReminderEnabled: _progressPhoto,
      dailyHabitReminderEnabled: _dailyHabit,
      nutritionReminderEnabled: _nutrition,
      waterReminderEnabled: _water,
      monthlyRecapReminderEnabled: _monthlyRecap,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _savedBanner = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formattedTime = DateFormat.jm(locale).format(
      DateTime(2026, 1, 1, _reminderTime.hour, _reminderTime.minute),
    );

    return SnaparaScaffold(
      header: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 16, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Row(
            children: [
              BackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/profile');
                  }
                },
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SnaparaBrandMark(size: 20),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.showcaseBrand,
                        overflow: TextOverflow.ellipsis,
                        style: context.readingText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.showcaseProfile,
                icon: const Icon(Icons.person_outline_rounded, size: 20),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(SnaparaSpace.minTarget),
                ),
                onPressed: () => context.go('/profile'),
              ),
            ],
          ),
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaHeading(s.settingsNotifications, page: true),
          const SizedBox(height: SnaparaSpace.xs),
          Text(
            s.notificationsManageSubtitle,
            style: context.secondaryText.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: palette.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      s.journeyEncryptedVaultLabel,
                      overflow: TextOverflow.ellipsis,
                      style: context.metadata.copyWith(
                        color: palette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          // Card 1: Daily Check-In + Reminder Time
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _NotificationSwitchRow(
                  title: s.journeyDailyCheckInLabel,
                  subtitle: s.notificationsDailySubtitle,
                  value: _dailyCheckIn,
                  onChanged: (v) => setState(() {
                    _dailyCheckIn = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                InkWell(
                  onTap: !_dailyCheckIn
                      ? null
                      : () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _reminderTime,
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _reminderTime = picked;
                              _savedBanner = false;
                            });
                          }
                        },
                  splashFactory: NoSplash.splashFactory,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: SnaparaSpace.minTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SnaparaSpace.lg,
                        vertical: SnaparaSpace.md,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SnaparaSpace.sm,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          Text(
                            s.notificationsReminderTimeLabel,
                            style: context.readingText.copyWith(
                              color: _dailyCheckIn
                                  ? palette.onSurface
                                  : palette.onSurfaceVariant,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SnaparaSpace.md,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceContainerHigh,
                              borderRadius: SnaparaShape.control,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formattedTime,
                                  style: context.secondaryText.copyWith(
                                    color: _dailyCheckIn
                                        ? palette.onSurface
                                        : palette.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: palette.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          // Card 2: Reminders & Alerts
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaSpace.lg,
                    SnaparaSpace.md,
                    SnaparaSpace.lg,
                    SnaparaSpace.xs,
                  ),
                  child: Text(
                    s.notificationsRemindersSection,
                    style: context.sectionTitle,
                  ),
                ),
                _NotificationSwitchRow(
                  title: s.notificationsProgressPhotoTitle,
                  subtitle: s.notificationsProgressPhotoSubtitle,
                  value: _progressPhoto,
                  onChanged: (v) => setState(() {
                    _progressPhoto = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsDailyHabitTitle,
                  subtitle: s.notificationsDailyHabitSubtitle,
                  value: _dailyHabit,
                  onChanged: (v) => setState(() {
                    _dailyHabit = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsNutritionTitle,
                  subtitle: s.notificationsNutritionSubtitle,
                  value: _nutrition,
                  onChanged: (v) => setState(() {
                    _nutrition = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsWaterTitle,
                  subtitle: s.notificationsWaterSubtitle,
                  value: _water,
                  onChanged: (v) => setState(() {
                    _water = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsWeeklyProgressTitle,
                  subtitle: s.notificationsWeeklyProgressSubtitle,
                  value: _weeklyProgress,
                  onChanged: (v) => setState(() {
                    _weeklyProgress = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsMonthlyRecapTitle,
                  subtitle: s.notificationsMonthlyRecapSubtitle,
                  value: _monthlyRecap,
                  onChanged: (v) => setState(() {
                    _monthlyRecap = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsBackupTitle,
                  subtitle: s.notificationsBackupSubtitle,
                  value: _backupReminder,
                  onChanged: (v) => setState(() {
                    _backupReminder = v;
                    _savedBanner = false;
                  }),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _NotificationSwitchRow(
                  title: s.notificationsMilestoneTitle,
                  subtitle: s.notificationsMilestoneSubtitle,
                  value: _milestoneAlerts,
                  onChanged: (v) => setState(() {
                    _milestoneAlerts = v;
                    _savedBanner = false;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          // Card 3: System Alerts
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaSpace.lg,
                    SnaparaSpace.md,
                    SnaparaSpace.lg,
                    SnaparaSpace.xs,
                  ),
                  child: Text(
                    s.notificationsSystemSection,
                    style: context.sectionTitle,
                  ),
                ),
                _NotificationSwitchRow(
                  title: s.notificationsSecurityTitle,
                  subtitle: s.notificationsSecuritySubtitle,
                  value: _securityNotifications,
                  onChanged: (v) => setState(() {
                    _securityNotifications = v;
                    _savedBanner = false;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaStatus(
            s.settingsNotificationsNote,
            icon: Icons.info_outline_rounded,
          ),
          if (_savedBanner) ...[
            const SizedBox(height: SnaparaSpace.sm),
            Semantics(
              liveRegion: true,
              child: SnaparaStatus(
                s.notificationsSavedMessage,
                icon: Icons.check_circle_outline_rounded,
              ),
            ),
          ],
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaAction(
            label: s.notificationsSaveAction,
            onPressed: _saving ? null : _saveSettings,
          ),
        ],
      ),
      dock: const SnaparaTabDock(),
    );
  }
}

class _NotificationSwitchRow extends StatelessWidget {
  const _NotificationSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.lg,
              vertical: SnaparaSpace.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.readingText),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.metadata.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                Switch.adaptive(
                  value: value,
                  activeTrackColor: palette.primary,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
