import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/domain/account_boundary.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../billing/presentation/billing_controller.dart';
import '../../health/domain/health_sync.dart';
import '../../health/presentation/health_sync_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../videos/presentation/transformation_video_controller.dart';
import 'snapara_tab_dock.dart';

/// Screen 54 (Settings 01) — Grouped Settings Main + Screen 78 Sign Out dialog.
///
/// Accessed exclusively from Home's top-right Settings icon without modifying
/// the 5-tab navigation shell or Home's locked layout.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.auth,
    required this.accountBoundary,
    required this.preferences,
    this.billing,
    this.videos,
    this.backup,
    this.journeys,
    this.progress,
    this.healthSync,
    this.onVaultDataChanged,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;
  final BillingController? billing;
  final TransformationVideoController? videos;
  final PreferencesController preferences;
  final VaultBackupController? backup;
  final JourneyController? journeys;
  final ProgressController? progress;
  final HealthSyncController? healthSync;
  final VoidCallback? onVaultDataChanged;

  String _languageName(AppLocalizations s, Locale? locale) {
    if (locale == null) return s.languageFollowDevice;
    return AppPreferences.nativeNameForLocale(locale);
  }

  String _appearanceName(AppLocalizations s, ThemeMode mode) => switch (mode) {
    ThemeMode.light => s.themeLight,
    ThemeMode.dark => s.themeDark,
    ThemeMode.system => s.themeSystem,
  };

  String _planName(AppLocalizations s, PlanTier? plan) => switch (plan) {
    PlanTier.pro => s.planPremiumName,
    PlanTier.premiumPlus => s.planPremiumPlusName,
    _ => s.planFreeCardTitle,
  };

  String _formatReminderTime(
    AppLocalizations s,
    String locale,
    bool enabled,
    int hour,
    int minute,
  ) {
    if (!enabled) return s.reportsFaceMaskShortNone;
    return DateFormat.jm(locale).format(DateTime(2026, 1, 1, hour, minute));
  }

  /// Screen 78 — Sign Out Confirmation Dialog.
  /// Returns to Welcome without silently deleting local photos, videos, or vault data.
  Future<void> _confirmSignOut(BuildContext context) async {
    final s = AppLocalizations.of(context);
    final confirmed =
        await showAdaptiveDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog.adaptive(
            title: Text(s.signOutConfirmTitle),
            content: Text(s.signOutConfirmBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(s.cancelAction),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(s.authSignOut),
              ),
            ],
          ),
        ) ??
        false;
    if (confirmed && context.mounted) {
      await auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([
        auth,
        accountBoundary,
        preferences,
        ?billing,
        ?videos,
        ?backup,
        ?healthSync,
      ]),
      builder: (context, _) {
        final summary = accountBoundary.summary;
        final plan = summary?.plan ?? PlanTier.free;
        final displayName = auth.displayName ?? summary?.displayName;
        final email = auth.email;
        final accountTrailing = (displayName != null && displayName.isNotEmpty)
            ? displayName
            : (email ?? '');
        final unitsTrailing =
            preferences.measurementSystem == MeasurementSystem.metric
            ? s.unitsMetricTitle
            : s.unitsImperialTitle;
        final reminderSummary = _formatReminderTime(
          s,
          locale,
          preferences.dailyCheckInEnabled,
          preferences.dailyCheckInHour,
          preferences.dailyCheckInMinute,
        );
        final healthTrailing = switch (healthSync?.snapshot.status) {
          HealthConnectionStatus.connected => s.healthStatusConnected,
          HealthConnectionStatus.disconnected => s.healthStatusDisconnected,
          _ => s.settingsOnDeviceValue,
        };
        final creditsCount = videos?.availableCredits ?? 0;

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SnaparaSpace.minTarget,
                ),
                child: Row(
                  children: [
                    BackButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaSpace.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: context.palette.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SnaparaBrandMark(size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  s.showcaseBrand,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.secondaryText.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.settingsPrivacyCenterRow,
                      icon: const Icon(Icons.shield_outlined, size: 20),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(SnaparaSpace.minTarget),
                      ),
                      onPressed: () => context.push('/profile/privacy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xs),
              SnaparaHeading(s.settingsTitle, page: true),
              const SizedBox(height: SnaparaSpace.lg),

              // 1. PREFERENCES
              _SettingsGroupCard(
                header: s.settingsSectionPreferences,
                rows: [
                  _SettingsNavRow(
                    icon: Icons.language_rounded,
                    title: s.showcaseLanguage,
                    trailingValue: _languageName(s, preferences.locale),
                    onTap: () => context.push('/language'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.contrast_rounded,
                    title: s.settingsAppearanceRow,
                    trailingValue: _appearanceName(s, preferences.themeMode),
                    onTap: () => context.push('/profile/appearance'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.straighten_rounded,
                    title: s.settingsMeasurementUnitsRow,
                    trailingValue: unitsTrailing,
                    onTap: () => context.push('/profile/units'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.notifications_none_rounded,
                    title: s.settingsRemindersNotificationsRow,
                    trailingValue: reminderSummary,
                    onTap: () => context.push('/profile/notifications'),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),

              // 2. ACCOUNT
              _SettingsGroupCard(
                header: s.settingsSectionAccount,
                rows: [
                  _SettingsNavRow(
                    icon: Icons.person_outline_rounded,
                    title: s.settingsAccountSecurityRow,
                    trailingValue: accountTrailing.isEmpty
                        ? null
                        : accountTrailing,
                    onTap: () => context.push('/profile/account-security'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.shield_outlined,
                    title: s.settingsPrivacyCenterRow,
                    trailingWidget: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: context.palette.onSurfaceVariant,
                    ),
                    onTap: () => context.push('/profile/privacy'),
                  ),
                  if (healthSync != null)
                    _SettingsNavRow(
                      icon: Icons.favorite_border_rounded,
                      title: s.settingsConnectedHealthRow,
                      trailingValue: healthTrailing,
                      onTap: () => context.push('/profile/health-sync'),
                    ),
                  if (backup != null)
                    _SettingsNavRow(
                      icon: Icons.storage_outlined,
                      title: s.settingsStorageDataRow,
                      trailingValue: s.settingsOnDeviceValue,
                      onTap: () => context.push('/profile/storage-backup'),
                    ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),

              // 3. SUBSCRIPTION & BILLING
              _SettingsGroupCard(
                header: s.settingsSectionSubscriptionBilling,
                rows: [
                  _SettingsNavRow(
                    icon: Icons.workspace_premium_outlined,
                    title: s.settingsMySubscriptionRow,
                    trailingValue: _planName(s, plan),
                    onTap: () => context.push('/profile/plan-billing'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.bolt_rounded,
                    title: s.settingsCreditsRow,
                    trailingValue: s.videosConfirmBalanceValue(creditsCount),
                    onTap: () => context.push('/profile/credits'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.receipt_long_outlined,
                    title: s.settingsBillingHistoryRow,
                    onTap: () => context.push('/profile/billing-history'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.description_outlined,
                    title: s.settingsInvoicesReceiptsRow,
                    onTap: () => context.push('/profile/invoices'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.restore_rounded,
                    title: s.settingsRestorePurchasesRow,
                    onTap: () => context.push('/profile/restore-purchases'),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),

              // 4. SUPPORT
              _SettingsGroupCard(
                header: s.settingsSectionSupport,
                rows: [
                  _SettingsNavRow(
                    icon: Icons.help_outline_rounded,
                    title: s.settingsHelpLegalRow,
                    trailingValue: '1.0.0',
                    onTap: () => context.push('/profile/about'),
                  ),
                  _SettingsNavRow(
                    icon: Icons.logout_rounded,
                    title: s.authSignOut,
                    titleColor: context.palette.error,
                    showChevron: false,
                    onTap: auth.working
                        ? null
                        : () => _confirmSignOut(context),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaStatus(
                s.privacyGuaranteeBody,
                icon: Icons.lock_outline_rounded,
              ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.header, required this.rows});

  final String header;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(
          start: SnaparaSpace.xs,
          bottom: SnaparaSpace.xs,
        ),
        child: Text(
          header,
          style: context.metadata.copyWith(
            color: context.palette.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
      SnaparaSurface(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SnaparaDivider(indent: SnaparaSpace.lg),
              rows[i],
            ],
          ],
        ),
      ),
    ],
  );
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.title,
    this.trailingValue,
    this.trailingWidget,
    this.titleColor,
    this.showChevron = true,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? trailingValue;
  final Widget? trailingWidget;
  final Color? titleColor;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaSpace.lg,
            vertical: SnaparaSpace.md,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow =
                  context.expandedText || constraints.maxWidth < 260;
              if (narrow) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        icon,
                        size: 20,
                        color: titleColor ?? context.palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: SnaparaSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: context.readingText.copyWith(
                              color: titleColor,
                            ),
                          ),
                          if (trailingValue != null) ...[
                            const SizedBox(height: 2),
                            Text(trailingValue!, style: context.secondaryText),
                          ],
                        ],
                      ),
                    ),
                    if (showChevron)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: context.palette.onSurfaceVariant,
                      ),
                  ],
                );
              }
              return Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: titleColor ?? context.palette.onSurfaceVariant,
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: context.readingText.copyWith(color: titleColor),
                    ),
                  ),
                  if (trailingValue != null) ...[
                    const SizedBox(width: SnaparaSpace.sm),
                    Flexible(
                      child: Text(
                        trailingValue!,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: context.secondaryText,
                      ),
                    ),
                  ],
                  if (trailingWidget != null) ...[
                    const SizedBox(width: SnaparaSpace.sm),
                    trailingWidget!,
                  ],
                  if (showChevron) ...[
                    const SizedBox(width: SnaparaSpace.xs),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
