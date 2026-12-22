import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

/// Plan tiers, active subscription status, Restore Purchases button state, and
/// billing-issue / grace-period banner.
class SnaparaPaywallScreen extends StatefulWidget {
  const SnaparaPaywallScreen({
    this.showBillingGraceBanner = true,
    super.key,
  });

  final bool showBillingGraceBanner;

  @override
  State<SnaparaPaywallScreen> createState() => _SnaparaPaywallScreenState();
}

class _SnaparaPaywallScreenState extends State<SnaparaPaywallScreen> {
  String _selectedTier = 'annual';
  bool _restoreAttempted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Snapara Pro',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.showBillingGraceBanner) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SnaparaTokens.surfaceCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: SnaparaTokens.accentLime.withValues(alpha: 0.45),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: SnaparaTokens.accentLime,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Billing Grace Period: Update your Play / App Store payment method to keep Pro access uninterrupted.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          SnaparaGlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Subscription Status',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Active • Renews via Store Billing',
                        style: TextStyle(
                          fontSize: 12,
                          color: SnaparaTokens.accentSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Chip(
                  backgroundColor: SnaparaTokens.surfaceBase,
                  side: const BorderSide(color: SnaparaTokens.borderHairline),
                  label: const Text(
                    'PRO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: SnaparaTokens.accentLime,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PlanTierCard(
            title: 'Annual Pro',
            subtitle: 'Best value • Full simulation horizons & exports',
            price: r'$79.99 / yr',
            selected: _selectedTier == 'annual',
            onTap: () => setState(() => _selectedTier = 'annual'),
          ),
          const SizedBox(height: 10),
          _PlanTierCard(
            title: 'Monthly Pro',
            subtitle: 'Flexible billing • Cancel anytime in store settings',
            price: r'$9.99 / mo',
            selected: _selectedTier == 'monthly',
            onTap: () => setState(() => _selectedTier = 'monthly'),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: SnaparaTokens.textPrimary,
                side: const BorderSide(color: SnaparaTokens.borderHairline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => setState(() => _restoreAttempted = true),
              child: Text(
                _restoreAttempted
                    ? 'Restore Purchases Checked'
                    : 'Restore Purchases',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Subscriptions are managed by your device app store. AI simulations and nutritional estimates are illustrative only—not guaranteed outcomes or medical advice. Operated by Flashframe Management LLC.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: SnaparaTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTierCard extends StatelessWidget {
  const _PlanTierCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SnaparaTokens.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? SnaparaTokens.accentLime
                : SnaparaTokens.borderHairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: SnaparaTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              price,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected
                    ? SnaparaTokens.accentLime
                    : SnaparaTokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
