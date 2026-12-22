import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

/// First-launch onboarding, biometric/passcode vault setup, and explicit
/// AI simulation & nutritional estimate consent before capture.
class SnaparaOnboardingConsentScreen extends StatefulWidget {
  const SnaparaOnboardingConsentScreen({this.onContinue, super.key});

  final VoidCallback? onContinue;

  @override
  State<SnaparaOnboardingConsentScreen> createState() =>
      _SnaparaOnboardingConsentScreenState();
}

class _SnaparaOnboardingConsentScreenState
    extends State<SnaparaOnboardingConsentScreen> {
  bool _vaultLockOnOpen = true;
  bool _acknowledgedDisclaimers = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Welcome to Snapara',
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
          const Text(
            'PRIVATE BY DESIGN',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: SnaparaTokens.accentSoft,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Set up your encrypted vault before your first check-in.',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 26,
              height: 1.16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: SnaparaTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          SnaparaGlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Biometric / Passcode Vault Lock',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Require device screen lock to open private photos and local vault records.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: SnaparaTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: _vaultLockOnOpen,
                  activeThumbColor: SnaparaTokens.bgPure,
                  activeTrackColor: SnaparaTokens.accentLime,
                  onChanged: (v) => setState(() => _vaultLockOnOpen = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Before You Capture',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'AI-generated body transformation simulations and nutritional estimates are illustrative projections only—never guaranteed physical outcomes, clinical predictions, or medical advice. Operated by Flashframe Management LLC.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: SnaparaTokens.accentLime,
                    checkColor: SnaparaTokens.bgPure,
                    side: const BorderSide(color: SnaparaTokens.borderHairline),
                    value: _acknowledgedDisclaimers,
                    onChanged: (v) =>
                        setState(() => _acknowledgedDisclaimers = v ?? false),
                    title: const Text(
                      'I understand simulations and nutrition estimates are not medical advice or guaranteed outcomes.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: SnaparaTokens.accentLime,
                foregroundColor: SnaparaTokens.bgPure,
                disabledBackgroundColor: SnaparaTokens.surfaceCard,
                disabledForegroundColor: SnaparaTokens.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _acknowledgedDisclaimers ? widget.onContinue : null,
              child: const Text(
                'Continue to Capture',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
