import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../domain/billing_plan.dart';
import 'billing_controller.dart';

/// Screens 63–66 (Settings 10) — My Subscription / Subscription Plans,
/// Manage Subscription, Change Subscription Plan, and Cancel Subscription.
///
/// Pricing is strictly fixed to:
/// - Free: $0 · 0 monthly credits
/// - Premium: $9.99/month · 500 monthly credits
/// - Premium Plus: $14.99/month · 1,500 monthly credits
/// No annual plans, free trials, discounts, credit rollover, or expiration.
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

  String _planDisplayName(AppLocalizations s, SubscriptionPlanOption plan) =>
      switch (plan) {
        SubscriptionPlanOption.free => s.planFreeCardTitle,
        SubscriptionPlanOption.premium => s.planPremiumName,
        SubscriptionPlanOption.premiumPlus => s.planPremiumPlusName,
      };

  Future<void> _openChangePlanSheet(
    BuildContext context,
    SubscriptionPlanOption activePlan,
  ) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.planChangePlanAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.planManageStoreBody, style: sheetCtx.secondaryText),
          const SizedBox(height: SnaparaSpace.md),
          for (final option in const [
            SubscriptionPlanOption.premium,
            SubscriptionPlanOption.premiumPlus,
          ]) ...[
            SnaparaAction(
              label:
                  '${_planDisplayName(s, option)} · ${option == SubscriptionPlanOption.premium ? s.planPremiumPrice : s.planPremiumPlusPrice}',
              kind: option == activePlan
                  ? SnaparaActionStyle.secondary
                  : SnaparaActionStyle.primary,
              onPressed: widget.billing.busy
                  ? null
                  : () async {
                      Navigator.pop(sheetCtx);
                      widget.billing.selectSubscriptionPlanOption(option);
                      final res = await widget.billing.purchasePlanOption(
                        option,
                      );
                      if (res.status == BillingOutcomeStatus.updated &&
                          context.mounted) {
                        await widget.accountBoundary.retry();
                      }
                    },
            ),
            const SizedBox(height: SnaparaSpace.sm),
          ],
        ],
      ),
    );
  }

  Future<void> _openCancelSubscriptionSheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.planCancelSubscriptionAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.planCancelConfirmBody, style: sheetCtx.readingText),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaAction(
            label: s.billingManageAction,
            icon: Icons.open_in_new_rounded,
            kind: SnaparaActionStyle.secondary,
            outlined: true,
            onPressed: widget.billing.busy
                ? null
                : () async {
                    Navigator.pop(sheetCtx);
                    await widget.billing.openPlatformSubscriptionManagement();
                  },
          ),
        ],
      ),
    );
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
        final activeOption = SubscriptionPlanOption.fromPlanTier(summary?.plan);
        final selectedOption = billing.selectedPlan;
        final busy = billing.busy;
        final result = billing.lastResult;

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
              title: s.settingsMySubscriptionRow,
              trailing: const SnaparaBrandMark(size: 22),
            ),
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.sm),
              // Free Plan Card ($0)
              _SubscriptionPlanCard(
                title: s.planFreeCardTitle,
                price: s.planFreePrice,
                creditsBadge: s.planFreeCreditsBadge,
                features: [
                  s.planFreeFeatureJourney,
                  s.planFreeFeatureBackup,
                  s.planFreeFeatureReports,
                ],
                isCurrent: activeOption == SubscriptionPlanOption.free,
                isSelected: selectedOption == SubscriptionPlanOption.free,
                currentBadgeLabel: s.planActiveChip,
                onTap: () => billing.selectSubscriptionPlanOption(
                  SubscriptionPlanOption.free,
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Premium Plan Card ($9.99/month · 500 monthly credits)
              _SubscriptionPlanCard(
                title: s.planPremiumName,
                price: billing.storePrices.monthlyPrice ?? s.planPremiumPrice,
                creditsBadge: s.planPremiumCreditsBadge,
                features: [
                  s.planProFeatureUnlimited,
                  s.planProFeatureNoWatermark,
                  s.planProFeatureStudio,
                  s.planProFeatureAdvancedReports,
                ],
                isCurrent: activeOption == SubscriptionPlanOption.premium,
                isSelected: selectedOption == SubscriptionPlanOption.premium,
                currentBadgeLabel: s.planActiveChip,
                validUntilLabel:
                    activeOption == SubscriptionPlanOption.premium &&
                        summary?.validUntil != null
                    ? s.planValidUntilBadge(
                        DateFormat.yMMMd(
                          locale,
                        ).format(summary!.validUntil!.toLocal()),
                      )
                    : null,
                onTap: () => billing.selectSubscriptionPlanOption(
                  SubscriptionPlanOption.premium,
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Premium Plus Plan Card ($14.99/month · 1,500 monthly credits)
              _SubscriptionPlanCard(
                title: s.planPremiumPlusName,
                price: s.planPremiumPlusPrice,
                creditsBadge: s.planPremiumPlusCreditsBadge,
                features: [
                  s.planProFeatureUnlimited,
                  s.planProFeatureNoWatermark,
                  s.planProFeatureStudio,
                  s.planProFeatureAdvancedReports,
                  s.planProFeaturePriorityBackup,
                ],
                isCurrent: activeOption == SubscriptionPlanOption.premiumPlus,
                isSelected:
                    selectedOption == SubscriptionPlanOption.premiumPlus,
                currentBadgeLabel: s.planActiveChip,
                validUntilLabel:
                    activeOption == SubscriptionPlanOption.premiumPlus &&
                        summary?.validUntil != null
                    ? s.planValidUntilBadge(
                        DateFormat.yMMMd(
                          locale,
                        ).format(summary!.validUntil!.toLocal()),
                      )
                    : null,
                onTap: () => billing.selectSubscriptionPlanOption(
                  SubscriptionPlanOption.premiumPlus,
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),

              SnaparaAction(
                label: s.planSelectAction,
                onPressed:
                    busy || selectedOption == SubscriptionPlanOption.free
                    ? null
                    : () async {
                        final res = await billing.purchasePlanOption(
                          selectedOption,
                        );
                        if (res.status == BillingOutcomeStatus.updated &&
                            context.mounted) {
                          await accountBoundary.retry();
                        }
                      },
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Manage / Change / Cancel Subscription (Screens 64–66)
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.planManageSubscriptionAction,
                      style: context.sectionTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(s.planManageStoreBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    Wrap(
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.sm,
                      children: [
                        SnaparaAction(
                          label: s.planChangePlanAction,
                          icon: Icons.swap_horiz_rounded,
                          kind: SnaparaActionStyle.secondary,
                          onPressed: busy
                              ? null
                              : () =>
                                    _openChangePlanSheet(context, activeOption),
                        ),
                        SnaparaAction(
                          label: s.planCancelSubscriptionAction,
                          icon: Icons.cancel_outlined,
                          kind: SnaparaActionStyle.secondary,
                          outlined: true,
                          onPressed: busy
                              ? null
                              : () => _openCancelSubscriptionSheet(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.sm),
              Center(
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
                  ),
                  child: Text(
                    s.planRestoreAction,
                    style: context.secondaryText.copyWith(
                      color: context.accentInk,
                      fontWeight: FontWeight.w600,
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

class _SubscriptionPlanCard extends StatelessWidget {
  const _SubscriptionPlanCard({
    required this.title,
    required this.price,
    required this.creditsBadge,
    required this.features,
    required this.isCurrent,
    required this.isSelected,
    required this.currentBadgeLabel,
    required this.onTap,
    this.validUntilLabel,
  });

  final String title;
  final String price;
  final String creditsBadge;
  final List<String> features;
  final bool isCurrent;
  final bool isSelected;
  final String currentBadgeLabel;
  final String? validUntilLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: palette.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.surface,
          side: BorderSide(
            color: isSelected
                ? context.accentInk
                : palette.outlineVariant.withValues(alpha: 0.7),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.sm,
                  runSpacing: SnaparaSpace.xs,
                  children: [
                    Text(
                      title,
                      style: context.sectionTitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      price,
                      style: context.sectionTitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.xs),
                Wrap(
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.brandAccent
                            : palette.surfaceContainerHighest,
                        borderRadius: SnaparaShape.pill,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        child: Text(
                          creditsBadge,
                          style: context.metadata.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppTheme.pureBlack
                                : palette.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (isCurrent)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.surfaceContainerHigh,
                          borderRadius: SnaparaShape.pill,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          child: Text(
                            currentBadgeLabel,
                            style: context.metadata.copyWith(
                              fontWeight: FontWeight.w600,
                              color: palette.onSurface,
                            ),
                          ),
                        ),
                      ),
                    if (validUntilLabel != null)
                      Text(validUntilLabel!, style: context.metadata),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
                for (var i = 0; i < features.length; i++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: isSelected
                              ? context.accentInk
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
                    const SizedBox(height: SnaparaSpace.xs),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
