import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 52 — Snapara 2.0 Manage Subscription.
///
/// Header `<`, `SNAPARA` mark, `Subscription`, current plan card (`Annual`,
/// `Renews through your app store`, `Status: Active`, `Next renewal: Shown in
/// store settings`), `Your benefits`, management rows (`Change plan`, `Restore
/// purchase`, `Billing history`), explicit archive exportability note (`Your
/// archive remains exportable.`), `Manage in store`, `Continue free after
/// expiry`, and confirmed 5-tab bottom shell with `Me` active.
class V2ManageSubscriptionScreen extends StatelessWidget {
  const V2ManageSubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final benefits = [
      s.v2SubBenefit1,
      s.v2SubBenefit2,
      s.v2SubBenefit3,
      s.v2SubBenefit4,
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
                      const SizedBox(width: SnaparaV2Space.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.appTitle.toUpperCase(),
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 9,
                              letterSpacing: 3,
                            ),
                          ),
                          Text(
                            s.v2MeSubscription,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2ManageSubCurrentPlan,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.limeSoft,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.v2SubAnnual,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                s.v2ManageSubRenewsStore,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const Divider(
                                height: 18,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2FilmStatusLabel,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2ChaptersActiveBadge,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.limeSoft,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ManageSubNextRenewal,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2ManageSubShownInStore,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ManageSubYourBenefits,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              for (var i = 0; i < benefits.length; i++) ...[
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: SnaparaV2Colors.limeSoft,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        benefits[i],
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (i < benefits.length - 1)
                                  const Divider(
                                    height: 14,
                                    color: SnaparaV2Colors.hairline,
                                  ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SubActionRow(
                                label: s.v2ManageSubChangePlan,
                                onTap: () =>
                                    context.go(SnaparaV2Routes.subscription),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SubActionRow(
                                label: s.v2SubRestorePurchase,
                                onTap: () {},
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _SubActionRow(
                                label: s.v2ManageSubBillingHistory,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2ManageSubArchiveExportable,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () {},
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
                              s.v2ManageSubManageInStore,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => context.go(SnaparaV2Routes.meVault),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2ManageSubContinueFreeExpiry),
                        ),
                      ],
                    ),
                  ),
                ),
                _ManageSubBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubActionRow extends StatelessWidget {
  const _SubActionRow({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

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
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 12,
                ),
              ),
            ),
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

class _ManageSubBottomNav extends StatelessWidget {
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
