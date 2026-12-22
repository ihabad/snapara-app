import 'package:material_ui/material_ui.dart';

import '../../../premium_showcase/presentation/snapara_dashboard_screen.dart';
import '../../../private_storage/presentation/private_vault_session_controller.dart';

/// Snapara 2.0 — Screen 05: Biometric Lock.
/// Face ID / Fingerprint setup card with plain-language copy ("Your data stays
/// encrypted on this device"), key enclave checklist, lime-green "ENABLE &
/// ENTER SNAPARA" CTA, and "Skip for now (Passcode only)" option.
class SnaparaV2BiometricLockScreen extends StatefulWidget {
  const SnaparaV2BiometricLockScreen({
    required this.onComplete,
    this.vaultSession,
    super.key,
  });

  final VoidCallback onComplete;
  final PrivateVaultSessionController? vaultSession;

  @override
  State<SnaparaV2BiometricLockScreen> createState() =>
      _SnaparaV2BiometricLockScreenState();
}

class _SnaparaV2BiometricLockScreenState
    extends State<SnaparaV2BiometricLockScreen> {
  bool _enabling = false;

  Future<void> _enableBiometrics() async {
    if (_enabling) return;
    setState(() => _enabling = true);
    try {
      final session = widget.vaultSession;
      final identity = session?.activeIdentity;
      if (session != null && identity != null) {
        await session.openAndLoadOverview(
          uid: identity.account,
          isOnlineVerified: true,
          interactiveUnlock: true,
          promptTitle: 'Enable Snapara Biometric Lock',
          promptSubtitle: 'Verify your identity to unlock your local vault.',
        );
      }
      if (!mounted) return;
      widget.onComplete();
    } finally {
      if (mounted) {
        setState(() => _enabling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SECURE BIOMETRICS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Local Biometric Enclave',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 22),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 30,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: SnaparaTokens.surfaceBase,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: SnaparaTokens.accentLime.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      ),
                      child: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.face_retouching_natural_rounded,
                            size: 38,
                            color: SnaparaTokens.accentLime,
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Icon(
                              Icons.verified_user_rounded,
                              size: 18,
                              color: SnaparaTokens.accentLime,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Biometric Security Enabled',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your data stays encrypted on this device. Your biometric key never leaves your secure enclave. No cloud access. Completely private.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              const _EnclaveCheckRow(label: 'SQLCipher Local Vault Lock'),
              const SizedBox(height: 10),
              const _EnclaveCheckRow(label: 'Biometric Key Derivation'),
              const SizedBox(height: 10),
              const _EnclaveCheckRow(
                label: 'Automatic 5-Attempt Fail-Safe Wipe',
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _enabling ? null : _enableBiometrics,
                  child: const Text(
                    'ENABLE & ENTER SNAPARA',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _enabling ? null : widget.onComplete,
                child: const Text(
                  'Skip for now (Passcode only)',
                  style: TextStyle(
                    fontSize: 12,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Operated by Flashframe Management LLC.',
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
    );
  }
}

class _EnclaveCheckRow extends StatelessWidget {
  const _EnclaveCheckRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.check_rounded,
            size: 16,
            color: SnaparaTokens.accentLime,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: SnaparaTokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
