import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 53 — Snapara 2.0 Privacy and Settings.
///
/// Header `<`, `Privacy and Settings`, `Privacy` rows, `Preferences` rows,
/// `Data` rows (`Export my archive`, `Storage`, guarded `Delete account`),
/// control notice, and confirmed 5-tab bottom shell with `Me` active.
class V2PrivacySettingsScreen extends StatelessWidget {
  const V2PrivacySettingsScreen({super.key});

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
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaV2Routes.meVault);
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
                          s.v2MePrivacySettings,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2SettingsPrivacyHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SettingsRow(
                                label: s.v2SettingsPhotosOnDevice,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.privacyIntro),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2SettingsAiProcessing,
                                onTap: () => context.go(
                                  SnaparaV2Routes.intelligenceHome,
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2SettingsHealthConnections,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.healthDetail),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2MeSharedReports,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.sharedReports),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ProfilePreferencesHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SettingsRow(
                                label: s.v2ProfileUnits,
                                trailing: s.v2ProfileMetric,
                                onTap: () {},
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2ProfileLanguage,
                                trailing: s.v2ProfileEnglish,
                                onTap: () {},
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2SettingsAppearance,
                                trailing: s.v2SettingsDark,
                                onTap: () {},
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2MeNotifications,
                                trailing: s.v2SettingsOn,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.notifications),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2SettingsDataHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SettingsRow(
                                label: s.v2SettingsExportArchive,
                                onTap: () => context.go(
                                  SnaparaV2Routes.reportExportPreview,
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2SettingsStorage,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.offlineSync),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SettingsRow(
                                label: s.v2SettingsDeleteAccount,
                                destructive: true,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2SettingsControlNotice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const _Part14BottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final String? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.md,
          vertical: SnaparaV2Space.sm + 4,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: destructive
                      ? SnaparaV2Colors.error
                      : SnaparaV2Colors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: const TextStyle(
                  color: SnaparaV2Colors.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
            ],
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

class _Part14BottomNav extends StatelessWidget {
  const _Part14BottomNav();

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
