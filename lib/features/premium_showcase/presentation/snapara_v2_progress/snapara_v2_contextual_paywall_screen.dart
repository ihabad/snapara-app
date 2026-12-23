import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 13: Contextual Paywall.
/// Modal/sheet layout with single clear anchor ("Annual Pro" at $8.33/mo,
/// Save 40%), "Monthly Pro" ($9.99/mo), "500 Credits · $1.99" pack,
/// "START 7-DAY FREE TRIAL" CTA, and fail-closed billing notice (never fakes
/// active Pro entitlements or optimistic purchase success).
class SnaparaV2ContextualPaywallScreen extends StatefulWidget {
  const SnaparaV2ContextualPaywallScreen({
    this.onClose,
    this.storeBillingLive = false,
    super.key,
  });

  final VoidCallback? onClose;
  final bool storeBillingLive;

  @override
  State<SnaparaV2ContextualPaywallScreen> createState() =>
      _SnaparaV2ContextualPaywallScreenState();
}

class _SnaparaV2ContextualPaywallScreenState
    extends State<SnaparaV2ContextualPaywallScreen> {
  String _selectedPlan = 'annual';
  String? _statusNotice;

  void _handlePurchaseTap() {
    if (!widget.storeBillingLive) {
      setState(() {
        _statusNotice =
            'Play Billing checkout & server receipt verification (playRtdnWebhook) are pending live store activation. No charge was made and Pro was not unlocked.';
      });
      return;
    }
    setState(() {
      _statusNotice = 'Opening Play Billing sheet...';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: SnaparaGlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: SnaparaTokens.textMuted,
                    ),
                    onPressed: widget.onClose,
                  ),
                ),
                const Text(
                  'SNAPARA PRO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Unlock Your Peak\nTelemetry',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 24,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 18),
                _PaywallTierCard(
                  selected: _selectedPlan == 'annual',
                  title: 'ANNUAL PRO',
                  badge: 'MOST POPULAR · SAVE 40%',
                  priceLine: r'$8.33 / mo',
                  subPrice: r'($99.99 billed annually)',
                  bullets: const [
                    'Unlimited AI Simulations',
                    'Full Biometric Vault',
                    'Pro Trend Analytics',
                  ],
                  onTap: () => setState(() => _selectedPlan = 'annual'),
                ),
                const SizedBox(height: 12),
                _PaywallTierCard(
                  selected: _selectedPlan == 'monthly',
                  title: r'MONTHLY PRO: $9.99 / mo',
                  subPrice: 'Cancel anytime · All features',
                  onTap: () => setState(() => _selectedPlan = 'monthly'),
                ),
                const SizedBox(height: 12),
                _PaywallTierCard(
                  selected: _selectedPlan == 'credits',
                  title: r'CREDIT PACKS: 500 Credits · $1.99',
                  subPrice: 'On-demand simulations & generation',
                  onTap: () => setState(() => _selectedPlan = 'credits'),
                ),
                if (_statusNotice != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceBase,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SnaparaTokens.accentLime.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _statusNotice!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: SnaparaTokens.accentLime,
                      foregroundColor: SnaparaTokens.bgPure,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _handlePurchaseTap,
                    child: const Text(
                      'START 7-DAY FREE TRIAL',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  r'Renews at $99.99/yr. Cancel anytime in Google Play or App Store.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaywallTierCard extends StatelessWidget {
  const _PaywallTierCard({
    required this.selected,
    required this.title,
    required this.subPrice,
    required this.onTap,
    this.badge,
    this.priceLine,
    this.bullets = const [],
  });

  final bool selected;
  final String title;
  final String? badge;
  final String? priceLine;
  final String subPrice;
  final List<String> bullets;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SnaparaTokens.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? SnaparaTokens.accentLime
                : SnaparaTokens.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: SnaparaTokens.accentLime,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.bgPure,
                      ),
                    ),
                  ),
              ],
            ),
            if (priceLine != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    priceLine!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: SnaparaTokens.textPrimary,
                    ),
                  ),
                  Text(
                    subPrice,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 4),
              Text(
                subPrice,
                style: const TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
            if (bullets.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final b in bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: SnaparaTokens.accentLime,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          b,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
