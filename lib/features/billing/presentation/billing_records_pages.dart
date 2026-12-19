import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import '../domain/billing_plan.dart';
import 'billing_controller.dart';

/// Screens 70–71 (Settings 12) — Manage Billing & Payment History.
class BillingHistoryPage extends StatefulWidget {
  const BillingHistoryPage({
    required this.billing,
    required this.uid,
    super.key,
  });

  final BillingController billing;
  final String uid;

  @override
  State<BillingHistoryPage> createState() => _BillingHistoryPageState();
}

class _BillingHistoryPageState extends State<BillingHistoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.uid.isNotEmpty) {
        unawaited(widget.billing.loadBillingHistory(widget.uid));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.billing,
      builder: (context, _) {
        final records = widget.billing.history;
        final result = widget.billing.lastResult;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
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
                  title: s.settingsBillingHistoryRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.planManageStoreBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.billingManageAction,
                      icon: Icons.open_in_new_rounded,
                      kind: SnaparaActionStyle.secondary,
                      onPressed: widget.billing.busy
                          ? null
                          : widget.billing.openPlatformSubscriptionManagement,
                    ),
                  ],
                ),
              ),
              if (result != null) ...[
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaStatus(
                  result.status == BillingOutcomeStatus.pendingStoreDeployment
                      ? s.planStorePendingNotice
                      : s.showcaseDone,
                  icon: Icons.info_outline_rounded,
                ),
              ],
              const SizedBox(height: SnaparaSpace.xl),
              if (widget.billing.loadingHistory)
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                )
              else if (records.isEmpty)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.billingHistoryEmptyTitle,
                  message: s.billingHistoryEmptyBody,
                )
              else
                SnaparaGroup(
                  rows: [
                    for (final item in records)
                      SnaparaRow(
                        icon: Icons.receipt_long_outlined,
                        title: '${item.title} · ${item.amountDisplay}',
                        subtitle: DateFormat.yMMMd(
                          locale,
                        ).format(item.dateUtc.toLocal()),
                      ),
                  ],
                ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

/// Screen 72 (Settings 13) — Invoices & Receipts.
class InvoicesReceiptsPage extends StatefulWidget {
  const InvoicesReceiptsPage({
    required this.billing,
    required this.uid,
    super.key,
  });

  final BillingController billing;
  final String uid;

  @override
  State<InvoicesReceiptsPage> createState() => _InvoicesReceiptsPageState();
}

class _InvoicesReceiptsPageState extends State<InvoicesReceiptsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.uid.isNotEmpty) {
        unawaited(widget.billing.loadBillingHistory(widget.uid));
      }
    });
  }

  Future<void> _openReceiptSheet(
    BuildContext context,
    BillingHistoryEntry entry,
  ) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateLabel = DateFormat.yMMMd(locale).format(entry.dateUtc.toLocal());
    final summaryText =
        '${entry.title} · ${entry.amountDisplay} · ${s.invoicesReceiptNumberLabel}: ${entry.receiptNumber ?? entry.id} · $dateLabel';

    await showSnaparaSheet<void>(
      context,
      title: entry.title,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaGroup(
            rows: [
              SnaparaRow(
                icon: Icons.receipt_outlined,
                title: s.invoicesReceiptNumberLabel,
                subtitle: entry.receiptNumber ?? entry.id,
              ),
              SnaparaRow(
                icon: Icons.payments_outlined,
                title: entry.amountDisplay,
                subtitle: dateLabel,
              ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaAction(
            label: s.invoicesCopyReceiptAction,
            icon: Icons.copy_rounded,
            kind: SnaparaActionStyle.secondary,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: summaryText));
              if (!sheetCtx.mounted) return;
              Navigator.pop(sheetCtx);
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(s.invoicesCopiedNotice)));
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.billing,
      builder: (context, _) {
        final invoices = widget.billing.invoices;
        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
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
                  title: s.settingsInvoicesReceiptsRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              if (widget.billing.loadingHistory)
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                )
              else if (invoices.isEmpty)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.invoicesEmptyTitle,
                  message: s.invoicesEmptyBody,
                )
              else
                SnaparaGroup(
                  rows: [
                    for (final item in invoices)
                      SnaparaRow(
                        icon: Icons.description_outlined,
                        title: '${item.title} · ${item.amountDisplay}',
                        subtitle:
                            '${s.invoicesReceiptNumberLabel}: ${item.receiptNumber ?? item.id} · ${DateFormat.yMMMd(locale).format(item.dateUtc.toLocal())}',
                        onTap: () => _openReceiptSheet(context, item),
                      ),
                  ],
                ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

/// Screen 73 (Settings 14) — Restore Purchases.
/// Restores active store subscriptions idempotently without duplicating credits.
class RestorePurchasesPage extends StatelessWidget {
  const RestorePurchasesPage({
    required this.billing,
    required this.accountBoundary,
    super.key,
  });

  final BillingController billing;
  final AccountBoundaryController accountBoundary;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([billing, accountBoundary]),
      builder: (context, _) {
        final result = billing.lastResult;
        final statusText = result == null
            ? null
            : switch (result.status) {
                BillingOutcomeStatus.updated => s.showcaseDone,
                BillingOutcomeStatus.pendingConfirmation =>
                  s.planPaymentPendingNotice,
                BillingOutcomeStatus.restoredNoActivePlan =>
                  s.planRestoredNoneNotice,
                BillingOutcomeStatus.pendingStoreDeployment =>
                  s.planStorePendingNotice,
                BillingOutcomeStatus.unavailable => s.workspaceErrorBody,
              };

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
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
                  title: s.settingsRestorePurchasesRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.restorePurchasesSubtitle, style: context.readingText),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaStatus(
                      s.restoreNoDuplicateNote,
                      icon: Icons.verified_user_outlined,
                    ),
                    const SizedBox(height: SnaparaSpace.lg),
                    SnaparaAction(
                      label: s.planRestoreAction,
                      icon: Icons.restore_rounded,
                      onPressed: billing.busy
                          ? null
                          : () async {
                              final res = await billing.restorePurchases();
                              if (res.status == BillingOutcomeStatus.updated &&
                                  context.mounted) {
                                await accountBoundary.retry();
                              }
                            },
                    ),
                  ],
                ),
              ),
              if (statusText != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                Semantics(
                  liveRegion: true,
                  child: SnaparaStatus(
                    statusText,
                    icon: result?.status == BillingOutcomeStatus.updated
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                  ),
                ),
              ],
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}
