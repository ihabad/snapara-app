import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 24: Credit Ledger & Receipts.
/// Fail-closed credit balance (defaults to 0 when store billing is pending),
/// transaction history, and Play Store / RTDN receipt sync status.
class SnaparaV2CreditLedgerScreen extends StatelessWidget {
  const SnaparaV2CreditLedgerScreen({
    this.availableCredits = 0,
    this.rtdnVerified = false,
    this.onBack,
    super.key,
  });

  final int availableCredits;
  final bool rtdnVerified;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CREDITS & TRANSACTIONS',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Secure balance & purchase ledger',
              style: TextStyle(
                fontSize: 11,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaGlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AVAILABLE BALANCE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(
                          Icons.toll_rounded,
                          size: 26,
                          color: SnaparaTokens.accentLime,
                        ),
                        Text(
                          '$availableCredits',
                          style: const TextStyle(
                            fontFamily: '.SF Pro Display',
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        const Text(
                          'CREDITS',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: SnaparaTokens.accentLime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rtdnVerified
                          ? r'Server-verified ledger · 500-Credit Pack ($1.99)'
                          : r'Fail-closed (PendingRemoteCreditsRepository) · 500-Credit Pack ($1.99) unlocks after Play Billing activation',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const SnaparaGlassCard(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaction History',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    SizedBox(height: 12),
                    _LedgerRow(
                      date: 'Pending Live Store',
                      label: 'No verified Play Store receipts yet',
                      delta: '0 Credits',
                      positive: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Play Store Receipt Sync',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rtdnVerified
                                ? 'RTDN webhook handshake active · playRtdnWebhook verified'
                                : 'playRtdnWebhook ACTIVE · awaiting live Play Console RTDN HTTP 204 test',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.35,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: rtdnVerified
                            ? SnaparaTokens.accentLime.withValues(alpha: 0.16)
                            : Colors.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        rtdnVerified ? 'VERIFIED' : 'PENDING',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: rtdnVerified
                              ? SnaparaTokens.accentLime
                              : Colors.amber,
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

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.date,
    required this.label,
    required this.delta,
    required this.positive,
  });

  final String date;
  final String label;
  final String delta;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          delta,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: positive ? SnaparaTokens.accentLime : Colors.redAccent,
          ),
        ),
      ],
    );
  }
}
