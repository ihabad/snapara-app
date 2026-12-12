import 'dart:async';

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
import '../domain/billing_plan.dart';
import 'billing_controller.dart';

class PlanBillingPage extends StatefulWidget {
  const PlanBillingPage({
    required this.accountBoundary,
    required this.billing,
    super.key,
  });

  final AccountBoundaryController accountBoundary;
  final BillingController billing;

  @override
  State<PlanBillingPage> createState() => _PlanBillingPageState();
}

class _PlanBillingPageState extends State<PlanBillingPage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.billing.loadStorePrices());
  }

  @override
  Widget build(BuildContext context) {
    final accountBoundary = widget.accountBoundary;
    final billing = widget.billing;
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([accountBoundary, billing]),
      builder: (context, _) {
        final summary = accountBoundary.summary;
        final isPro = summary?.plan == PlanTier.pro;
        final period = billing.selectedPeriod;
        final busy = billing.busy;
        final result = billing.lastResult;
        final monthlyPrice =
            billing.storePrices.monthlyPrice ?? s.planProMonthlyPrice;
        final annualPrice =
            billing.storePrices.annualPrice ?? s.planProAnnualPrice;

        final String? statusMessage;
        if (result == null) {
          statusMessage = null;
        } else {
          statusMessage = switch (result.status) {
            BillingOutcomeStatus.updated => s.showcaseDone,
            BillingOutcomeStatus.pendingConfirmation =>
              s.planPaymentPendingNotice,
            BillingOutcomeStatus.restoredNoActivePlan =>
              s.planRestoredNoneNotice,
            BillingOutcomeStatus.pendingStoreDeployment =>
              s.planStorePendingNotice,
            BillingOutcomeStatus.unavailable => s.workspaceErrorBody,
          };
        }

        return SnaparaScaffold(
          header: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 16, 0),
            child: SnaparaTopBar(
              leading: BackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/profile');
                  }
                },
              ),
              centerTitle: true,
              title: s.settingsPlanAndBilling,
              trailing: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: const SnaparaBrandMark(size: 22),
              ),
            ),
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.sm),
              Center(
                child: Column(
                  children: [
                    const SnaparaBrandMark(size: 36),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.planBillingPremiumTagline,
                      textAlign: TextAlign.center,
                      style: context.secondaryText.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              // Free Plan Card
              _PlanTierCard(
                title: s.planFreeCardTitle,
                price: s.planFreePrice,
                features: [
                  s.planFreeFeatureJourney,
                  s.planFreeFeatureBackup,
                  s.planFreeFeatureReports,
                ],
                isHighlighted: !isPro,
                highlightedAccent: false,
                footer: !isPro
                    ? Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SnaparaSpace.sm,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SnaparaSpace.md,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceContainerHigh,
                              borderRadius: SnaparaShape.control,
                            ),
                            child: Text(
                              s.planActiveChip,
                              style: context.metadata.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            s.planCurrentLabel,
                            style: context.metadata.copyWith(
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: SnaparaSpace.lg),
              // Snapara Pro Plan Card
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _PlanTierCard(
                    title: s.planProName,
                    price: period == BillingPeriod.monthly
                        ? monthlyPrice
                        : annualPrice,
                    secondaryPriceLine: period == BillingPeriod.monthly
                        ? '$annualPrice (${s.planSavePercent})'
                        : monthlyPrice,
                    secondaryAccentText: period == BillingPeriod.monthly
                        ? s.planSavePercent
                        : null,
                    features: [
                      s.planProFeatureUnlimited,
                      s.planProFeatureNoWatermark,
                      s.planProFeatureStudio,
                      s.planProFeatureAdvancedReports,
                      s.planProFeaturePriorityBackup,
                    ],
                    isHighlighted: true,
                    highlightedAccent: true,
                    footer: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isPro) ...[
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: SnaparaSpace.sm,
                            runSpacing: SnaparaSpace.xs,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SnaparaSpace.md,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.primary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: SnaparaShape.control,
                                ),
                                child: Text(
                                  s.planActiveChip,
                                  style: context.metadata.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: palette.primary,
                                  ),
                                ),
                              ),
                              Text(
                                summary?.validUntil != null
                                    ? s.planValidUntilBadge(
                                        DateFormat.yMMMd(locale).format(
                                          summary!.validUntil!.toLocal(),
                                        ),
                                      )
                                    : s.planCurrentLabel,
                                style: context.metadata.copyWith(
                                  color: palette.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SnaparaSpace.sm),
                        ],
                        Text(
                          s.backupIncludedFreePro,
                          style: context.metadata.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    top: -10,
                    end: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        s.planProPopularChip.toUpperCase(),
                        style: context.metadata.copyWith(
                          color: palette.onPrimary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              // Monthly / Annual segmented selector
              _BillingPeriodSelector(
                selected: period,
                monthlyTitle: s.planBillingMonthly,
                monthlyPrice: monthlyPrice,
                annualTitle: s.planBillingAnnual,
                annualPrice: annualPrice,
                saveBadge: s.planSavePercent,
                onSelect: busy ? null : billing.selectPeriod,
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaAction(
                label: s.planSelectAction,
                onPressed: busy
                    ? null
                    : () async {
                        final res = await billing.purchaseSelectedPlan();
                        if (res.status == BillingOutcomeStatus.updated &&
                            context.mounted) {
                          await accountBoundary.retry();
                        }
                      },
              ),
              const SizedBox(height: SnaparaSpace.xs),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: SnaparaSpace.minTarget,
                  ),
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final res = await billing.restorePurchases();
                            if (res.status == BillingOutcomeStatus.updated &&
                                context.mounted) {
                              await accountBoundary.retry();
                            }
                          },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(120, SnaparaSpace.minTarget),
                      foregroundColor: palette.primary,
                    ),
                    child: Text(
                      s.planRestoreAction,
                      style: context.secondaryText.copyWith(
                        color: palette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (statusMessage != null) ...[
                const SizedBox(height: SnaparaSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: SnaparaStatus(
                    statusMessage,
                    icon: result?.status == BillingOutcomeStatus.updated
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                  ),
                ),
              ],
              if (summary != null && !summary.remoteVerified) ...[
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaStatus(
                  s.planSyncPending,
                  icon: Icons.cloud_off_outlined,
                ),
              ],
              const SizedBox(height: SnaparaSpace.sm),
              Text(
                s.planCancelStoreNote,
                textAlign: TextAlign.center,
                style: context.metadata.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlanTierCard extends StatelessWidget {
  const _PlanTierCard({
    required this.title,
    required this.price,
    required this.features,
    required this.isHighlighted,
    required this.highlightedAccent,
    this.secondaryPriceLine,
    this.secondaryAccentText,
    this.footer,
  });

  final String title;
  final String price;
  final List<String> features;
  final bool isHighlighted;
  final bool highlightedAccent;
  final String? secondaryPriceLine;
  final String? secondaryAccentText;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = highlightedAccent
        ? palette.primary
        : isHighlighted
        ? palette.outlineVariant
        : palette.outlineVariant.withValues(alpha: 0.65);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: borderColor,
          width: highlightedAccent ? 1.5 : 1,
        ),
        boxShadow: highlightedAccent
            ? [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.14),
                  blurRadius: 16,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SnaparaSpace.sm,
              runSpacing: 4,
              children: [
                Text(
                  title,
                  style: context.sectionTitle.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: context.sectionTitle.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (secondaryPriceLine != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        secondaryPriceLine!,
                        style: context.metadata.copyWith(
                          color: secondaryAccentText != null
                              ? palette.primary
                              : palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            if (highlightedAccent) ...[
              const SnaparaDivider(),
              const SizedBox(height: SnaparaSpace.md),
            ],
            for (var i = 0; i < features.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: highlightedAccent
                          ? palette.primary
                          : palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Expanded(
                    child: Text(
                      features[i],
                      style: context.secondaryText.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              if (i < features.length - 1)
                const SizedBox(height: SnaparaSpace.sm),
            ],
            if (footer != null) ...[
              const SizedBox(height: SnaparaSpace.md),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}

class _BillingPeriodSelector extends StatelessWidget {
  const _BillingPeriodSelector({
    required this.selected,
    required this.monthlyTitle,
    required this.monthlyPrice,
    required this.annualTitle,
    required this.annualPrice,
    required this.saveBadge,
    required this.onSelect,
  });

  final BillingPeriod selected;
  final String monthlyTitle;
  final String monthlyPrice;
  final String annualTitle;
  final String annualPrice;
  final String saveBadge;
  final ValueChanged<BillingPeriod>? onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.control,
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _PeriodOption(
                  label: monthlyTitle,
                  sublabel: monthlyPrice,
                  selected: selected == BillingPeriod.monthly,
                  onTap: onSelect == null
                      ? null
                      : () => onSelect!(BillingPeriod.monthly),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: _PeriodOption(
                        label: annualTitle,
                        sublabel: annualPrice,
                        selected: selected == BillingPeriod.annual,
                        onTap: onSelect == null
                            ? null
                            : () => onSelect!(BillingPeriod.annual),
                      ),
                    ),
                    PositionedDirectional(
                      top: -10,
                      end: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          saveBadge,
                          style: context.metadata.copyWith(
                            color: palette.onPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({
    required this.label,
    required this.sublabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String sublabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? palette.surfaceContainerHigh : Colors.transparent,
        borderRadius: SnaparaShape.control,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.sm,
                vertical: SnaparaSpace.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.secondaryText.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? palette.onSurface
                          : palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sublabel,
                    textAlign: TextAlign.center,
                    style: context.metadata.copyWith(
                      color: selected
                          ? palette.onSurface
                          : palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
