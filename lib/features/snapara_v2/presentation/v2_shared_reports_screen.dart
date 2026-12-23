import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 54 — Snapara 2.0 Shared Reports.
///
/// Header `<`, `SNAPARA` mark, `Shared reports` + `You control every share.`,
/// active share card (`Sleep Routine report` + `Revoke access`), expired share
/// card (`Consistency summary`), explicit revocation notice (`Revoking stops
/// future access immediately.`), lime `Share a report`, and confirmed 5-tab
/// bottom shell with `Me` active.
class V2SharedReportsScreen extends StatefulWidget {
  const V2SharedReportsScreen({super.key});

  @override
  State<V2SharedReportsScreen> createState() => _V2SharedReportsScreenState();
}

class _V2SharedReportsScreenState extends State<V2SharedReportsScreen> {
  bool _revoked = false;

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
                            context.go(SnaparaV2Routes.privacySettings);
                          }
                        },
                      ),
                      const Spacer(),
                      Text(
                        s.appTitle.toUpperCase(),
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
                    ],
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
                          s.v2MeSharedReports,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2SharedReportsSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  _revoked
                                      ? s.v2SharedRevokedBadge
                                      : s.v2ChaptersActiveBadge,
                                  style: TextStyle(
                                    color: _revoked
                                        ? SnaparaV2Colors.error
                                        : SnaparaV2Colors.limeSoft,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.v2ArchiveSearchSleepReport,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                'coach@example.com',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2SharedExpiresLabel,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    '30 Dec 2026',
                                    style: TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2SharedDownloadsLabel,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2SettingsOff,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.md),
                              SizedBox(
                                height: 38,
                                child: OutlinedButton(
                                  onPressed: _revoked
                                      ? null
                                      : () => setState(() => _revoked = true),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: SnaparaV2Colors.error,
                                    side: BorderSide(
                                      color: SnaparaV2Colors.error.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                  ),
                                  child: Text(
                                    s.v2SharedRevokeAccess,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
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
                                s.v2SharedExpiredBadge,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.v2SharedConsistencySummary,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                'trainer@example.com',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.v2SharedAccessEnded,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2SharedRevokeNotice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ShareTitle,
                          icon: Icons.ios_share_rounded,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.notifications),
                        ),
                      ],
                    ),
                  ),
                ),
                _SharedBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SharedBottomNav extends StatelessWidget {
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
