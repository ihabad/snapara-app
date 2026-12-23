import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 49 — Snapara 2.0 Me and Personal Vault.
///
/// Header `Me`, archive summary card (`SA` badge, `Your archive`, `Private ·
/// Demo archive`), counts (`128 Photos`, `6 Chapters`, `3 Films`), `Personal
/// Vault` rows, `Account` rows, and confirmed 5-tab bottom shell with `Me`
/// active.
class V2MeVaultScreen extends StatelessWidget {
  const V2MeVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final vaultRows = [
      (
        Icons.photo_library_outlined,
        s.v2MeOriginalPhotos,
        SnaparaV2Routes.timelineArchive,
      ),
      (
        Icons.verified_user_outlined,
        s.v2MeProofSeals,
        SnaparaV2Routes.photoDetail,
      ),
      (
        Icons.favorite_outline_rounded,
        s.v2MeHealthRecords,
        SnaparaV2Routes.healthDetail,
      ),
      (
        Icons.upload_outlined,
        s.v2MeExports,
        SnaparaV2Routes.reportExportPreview,
      ),
      (
        Icons.description_outlined,
        s.v2MeSharedReports,
        SnaparaV2Routes.professionalSharing,
      ),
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
                        Text(
                          s.v2TabMe,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: InkWell(
                            onTap: () => context.go(SnaparaV2Routes.profileEdit),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: SnaparaV2Colors.lime,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Text(
                                    'SA',
                                    style: TextStyle(
                                      color: SnaparaV2Colors.onLime,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: SnaparaV2Space.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.v2MeYourArchive,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        s.v2MePrivateDemoSub,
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
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _CountTile(
                                count: '128',
                                label: s.v2FilterPhotos,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _CountTile(
                                count: '6',
                                label: s.v2TabChapters,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _CountTile(
                                count: '3',
                                label: s.v2FilterFilms,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2MePersonalVaultHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < vaultRows.length; i++) ...[
                                _NavRow(
                                  icon: vaultRows[i].$1,
                                  label: vaultRows[i].$2,
                                  onTap: () => context.go(vaultRows[i].$3),
                                ),
                                if (i < vaultRows.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: SnaparaV2Colors.hairline,
                                  ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2MeAccountHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _NavRow(
                                icon: Icons.workspace_premium_outlined,
                                label: s.v2MeSubscription,
                                badge: s.v2MeDemoPill,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.subscription),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NavRow(
                                icon: Icons.settings_outlined,
                                label: s.v2MePrivacySettings,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.privacyIntro),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _NavRow(
                                icon: Icons.notifications_none_rounded,
                                label: s.v2MeNotifications,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const _MeBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.count,
    required this.label,
  });

  final String count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2Card(
      color: SnaparaV2Colors.surface,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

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
            Icon(icon, size: 17, color: SnaparaV2Colors.textSecondary),
            const SizedBox(width: SnaparaV2Space.md),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
            if (badge != null) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: SnaparaV2Colors.lime.withValues(alpha: 0.14),
                  borderRadius: SnaparaV2Radius.pill,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: SnaparaV2Colors.limeSoft,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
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

class _MeBottomNav extends StatelessWidget {
  const _MeBottomNav();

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
