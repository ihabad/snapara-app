import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';
import 'snapara_v2_ecosystem_flags.dart';

/// Snapara 2.0 — Screen 33: Physical Recovery Key (paper / hardware seed).
/// Gated behind [SnaparaV2EcosystemFlags.hardwareRecoverySeedEnabled].
/// NEVER embeds or generates real cryptographic seed material in UI state;
/// renders strictly non-secret placeholder slots.
class SnaparaV2PhysicalRecoveryKeyScreen extends StatelessWidget {
  const SnaparaV2PhysicalRecoveryKeyScreen({
    this.flags = const SnaparaV2EcosystemFlags(),
    this.onBack,
    super.key,
  });

  final SnaparaV2EcosystemFlags flags;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    if (!flags.hardwareRecoverySeedEnabled) {
      return SnaparaV2FeatureGatedView(
        title: 'PHYSICAL RECOVERY KEY',
        reason:
            'Offline physical recovery key export is gated off until hardware enclave seed issuance is enabled.',
        onBack: onBack,
      );
    }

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
        title: const Text(
          'PHYSICAL RECOVERY KEY',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: SnaparaGlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'SNAPARA PRIVATE VAULT\nRECOVERY KEY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'OFF-GRID EMERGENCY DECRYPTION CERTIFICATE\nSTORE OFFLINE ONLY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceBase,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: SnaparaTokens.accentLime.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.qr_code_2_rounded,
                      size: 84,
                      color: SnaparaTokens.accentLime,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Secure QR Token Placeholder (Non-Secret Preview)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'RECOVERY SEED SLOTS (PLACEHOLDER TEMPLATE)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 1; i <= 12; i++)
                      Container(
                        width: 88,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: SnaparaTokens.surfaceBase,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: SnaparaTokens.borderHairline,
                          ),
                        ),
                        child: Text(
                          '$i. [slot-$i]',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'SQLCipher AES-256 · Generated Locally · Operated by Flashframe Management LLC.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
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
