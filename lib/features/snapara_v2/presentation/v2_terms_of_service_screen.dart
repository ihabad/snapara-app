import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 67: Terms of Service.
class V2TermsOfServiceScreen extends StatelessWidget {
  const V2TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    final sections = <(IconData, String)>[
      (Icons.person_outline, s.v2TermsAccountArchive),
      (Icons.credit_card_outlined, s.v2TermsSubscriptionsBilling),
      (Icons.verified_user_outlined, s.v2TermsAcceptableUse),
      (Icons.monitor_heart_outlined, s.v2TermsHealthDisclaimer),
      (Icons.logout_outlined, s.v2TermsEndingAccount),
    ];

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaV2Routes.aboutLegal);
                        }
                      },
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
                          Icons.arrow_back,
                          color: SnaparaV2Colors.textPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.v2TermsTitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.v2TermsSubtitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: SnaparaV2Colors.lime.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: SnaparaV2Colors.lime.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            color: SnaparaV2Colors.lime,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2TermsAdultsTitle,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.v2TermsAdultsBody,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < sections.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              color: SnaparaV2Colors.hairline,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  sections[i].$1,
                                  color: SnaparaV2Colors.textSecondary,
                                  size: 18,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    sections[i].$2,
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
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.v2TermsVersionNote,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SnaparaV2Colors.textPrimary,
                        side: const BorderSide(color: SnaparaV2Colors.hairline),
                        backgroundColor: SnaparaV2Colors.surfaceElevated,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: Text(
                        s.v2TermsDownloadCta,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
