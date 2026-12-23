import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 65: About and Legal.
class V2AboutLegalScreen extends StatelessWidget {
  const V2AboutLegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BackCircleButton(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.helpSupport);
                          }
                        },
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'S N A P A R A',
                              style: TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.v2TaglineLifeProgressStory,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 36),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.v2AboutLegalTitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          label: s.v2AboutVersionLabel,
                          value: s.v2AboutVersionValue,
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        _InfoRow(
                          label: s.v2AboutCategoryLabel,
                          value: s.v2AboutCategoryValue,
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.v2AboutAgeRatingLabel,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: SnaparaV2Colors.obsidian,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: SnaparaV2Colors.hairline,
                                  ),
                                ),
                                child: Text(
                                  s.v2AboutAgeRatingValue,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.v2AboutLegalSection,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        _LegalNavRow(
                          icon: Icons.description_outlined,
                          label: s.v2AboutTermsOfService,
                          onTap: () =>
                              context.push(SnaparaV2Routes.termsOfService),
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        _LegalNavRow(
                          icon: Icons.shield_outlined,
                          label: s.v2AboutPrivacyPolicy,
                          onTap: () =>
                              context.push(SnaparaV2Routes.privacyPolicy),
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        _LegalNavRow(
                          icon: Icons.monitor_heart_outlined,
                          label: s.v2AboutHealthDataNotice,
                          onTap: () =>
                              context.push(SnaparaV2Routes.privacyPolicy),
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        _LegalNavRow(
                          icon: Icons.code,
                          label: s.v2AboutOpenSourceLicenses,
                          onTap: () => showLicensePage(context: context),
                        ),
                        const Divider(
                          height: 1,
                          color: SnaparaV2Colors.hairline,
                        ),
                        _LegalNavRow(
                          icon: Icons.favorite_border,
                          label: s.v2AboutAcknowledgements,
                          onTap: () =>
                              context.push(SnaparaV2Routes.closingArchitecture),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: SnaparaV2Colors.lime,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.v2AboutNotMedicalDisclaimer,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _Part17BottomNav(),
          ],
        ),
      ),
    );
  }
}

class _BackCircleButton extends StatelessWidget {
  const _BackCircleButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: SnaparaV2Colors.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: SnaparaV2Colors.hairline),
        ),
        child: const Icon(
          Icons.chevron_left,
          color: SnaparaV2Colors.textPrimary,
          size: 20,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalNavRow extends StatelessWidget {
  const _LegalNavRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: SnaparaV2Colors.textSecondary, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: SnaparaV2Colors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _Part17BottomNav extends StatelessWidget {
  const _Part17BottomNav();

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
