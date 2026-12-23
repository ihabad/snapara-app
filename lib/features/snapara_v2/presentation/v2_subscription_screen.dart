import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 51 — Snapara 2.0 Subscription.
///
/// Header `<`, `SNAPARA` mark, `Your story, without limits.`, 5 benefits,
/// `Annual` (`Best value`, `Price shown before purchase`) and `Monthly`
/// (`Price shown before purchase`) store-priced plan cards, store cancellation
/// notice, lime `Continue`, `Restore purchase`, and `Continue free`.
class V2SubscriptionScreen extends StatefulWidget {
  const V2SubscriptionScreen({
    this.onRestorePurchase,
    this.onContinueFree,
    super.key,
  });

  final VoidCallback? onRestorePurchase;
  final VoidCallback? onContinueFree;

  @override
  State<V2SubscriptionScreen> createState() => _V2SubscriptionScreenState();
}

class _V2SubscriptionScreenState extends State<V2SubscriptionScreen> {
  bool _annualSelected = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final benefits = [
      s.v2SubBenefit1,
      s.v2SubBenefit2,
      s.v2SubBenefit3,
      s.v2SubBenefit4,
      s.v2SubBenefit5,
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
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
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.meVault);
                }
              },
            ),
            const Spacer(),
            Text(
              s.appTitle.toUpperCase(),
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 10,
                letterSpacing: 3,
              ),
            ),
            const Spacer(),
            const SizedBox(width: 40),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2SubHeadline,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          for (final b in benefits) ...[
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: SnaparaV2Colors.lime,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    b,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: SnaparaV2Space.md),
          _PlanCard(
            title: s.v2SubAnnual,
            subtitle: s.v2SubPriceBeforePurchase,
            badge: s.v2SubBestValue,
            selected: _annualSelected,
            onTap: () => setState(() => _annualSelected = true),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          _PlanCard(
            title: s.v2SubMonthly,
            subtitle: s.v2SubPriceBeforePurchase,
            selected: !_annualSelected,
            onTap: () => setState(() => _annualSelected = false),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2SubCancelAnytimeStore,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2CreateAccountSubmit,
            onPressed: () => context.go(SnaparaV2Routes.manageSubscription),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: widget.onRestorePurchase ?? () {},
                style: TextButton.styleFrom(
                  foregroundColor: SnaparaV2Colors.textPrimary,
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: Text(s.v2SubRestorePurchase),
              ),
              TextButton(
                onPressed:
                    widget.onContinueFree ??
                    () => context.go(SnaparaV2Routes.meVault),
                style: TextButton.styleFrom(
                  foregroundColor: SnaparaV2Colors.textSecondary,
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: Text(s.v2SubContinueFree),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? SnaparaV2Colors.surfaceElevated
          : SnaparaV2Colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaV2Radius.control,
        side: BorderSide(
          color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
          width: selected ? 1.3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SnaparaV2Space.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              color: SnaparaV2Colors.lime,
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
                                  color: SnaparaV2Colors.onLime,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? SnaparaV2Colors.lime
                    : SnaparaV2Colors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
