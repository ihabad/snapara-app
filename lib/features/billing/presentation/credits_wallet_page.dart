import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../videos/domain/transformation_video.dart';
import '../../videos/presentation/transformation_video_controller.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';

/// Screens 67–69 (Settings 11) — Credits Wallet, Purchase Credits
/// (`500 Credits for $1.99`), and Purchase Confirmation (only shown after
/// verified billing confirmation; handles pending/cancelled/failed honestly).
class CreditsWalletPage extends StatefulWidget {
  const CreditsWalletPage({
    required this.videos,
    required this.uid,
    super.key,
  });

  final TransformationVideoController videos;
  final String uid;

  @override
  State<CreditsWalletPage> createState() => _CreditsWalletPageState();
}

class _CreditsWalletPageState extends State<CreditsWalletPage> {
  CreditPackPurchaseStatus? _lastPurchaseStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.uid.isNotEmpty) {
        unawaited(widget.videos.refreshCredits(widget.uid));
      }
    });
  }

  Future<void> _purchaseExtraPack(BuildContext context) async {
    final result = await widget.videos.purchaseCreditPack500(widget.uid);
    if (!mounted) return;
    setState(() => _lastPurchaseStatus = result.status);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.videos,
      builder: (context, _) {
        final balance = widget.videos.availableCredits;
        final history = widget.videos.creditHistory;
        final purchasing = widget.videos.purchasingPack;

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
                  title: s.creditsWalletTitle,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.creditsCurrentBalanceLabel,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.videosConfirmBalanceValue(balance),
                      style: context.displayTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(s.creditsVideoCostInfo, style: context.secondaryText),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),

              // Purchase Credits Card (Screen 68)
              SnaparaSurface(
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
                          s.creditsExtraPackTitle,
                          style: context.sectionTitle,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppTheme.brandAccent,
                            borderRadius: SnaparaShape.pill,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              s.creditsExtraPackSubtitle,
                              style: context.metadata.copyWith(
                                color: AppTheme.pureBlack,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.videosBuyCreditPackAction,
                      icon: Icons.bolt_rounded,
                      onPressed: purchasing
                          ? null
                          : () => _purchaseExtraPack(context),
                    ),
                  ],
                ),
              ),

              // Purchase Confirmation / Pending / Cancelled / Failed (Screen 69)
              if (_lastPurchaseStatus != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                if (_lastPurchaseStatus == CreditPackPurchaseStatus.purchased)
                  SnaparaSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: context.successInk,
                            ),
                            const SizedBox(width: SnaparaSpace.sm),
                            Expanded(
                              child: Text(
                                s.creditsPurchaseConfirmedTitle,
                                style: context.sectionTitle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaSpace.xs),
                        Text(
                          s.creditsPurchaseConfirmedBody,
                          style: context.secondaryText,
                        ),
                      ],
                    ),
                  )
                else
                  SnaparaStatus(
                    switch (_lastPurchaseStatus!) {
                      CreditPackPurchaseStatus.pendingStoreDeployment =>
                        s.videosPackPendingNotice,
                      CreditPackPurchaseStatus.cancelled =>
                        s.creditsPurchaseCancelledNotice,
                      CreditPackPurchaseStatus.unavailable =>
                        s.creditsPurchaseFailedNotice,
                      CreditPackPurchaseStatus.purchased =>
                        s.creditsPurchaseConfirmedBody,
                    },
                    icon: Icons.info_outline_rounded,
                  ),
              ],

              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.creditsHistoryTitle),
              const SizedBox(height: SnaparaSpace.sm),
              if (history.isEmpty)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.creditsHistoryEmpty,
                )
              else
                SnaparaGroup(
                  rows: [
                    for (final item in history)
                      SnaparaRow(
                        icon: item.deltaCredits >= 0
                            ? Icons.add_circle_outline_rounded
                            : Icons.remove_circle_outline_rounded,
                        title: item.description,
                        subtitle:
                            '${DateFormat.yMMMd(locale).format(item.occurredAtUtc.toLocal())} · ${item.deltaCredits >= 0 ? '+${item.deltaCredits}' : '${item.deltaCredits}'}',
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
