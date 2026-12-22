import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 14: Local Private Vault.
/// Human-first "ENCRYPTED ON THIS DEVICE" status, biometric lock toggle,
/// encrypted media vault row, and expandable technical enclave specification
/// (SQLCipher, libsodium, device-bound Keystore).
class SnaparaV2LocalPrivateVaultScreen extends StatefulWidget {
  const SnaparaV2LocalPrivateVaultScreen({
    this.onBack,
    this.onOpenMediaVault,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onOpenMediaVault;

  @override
  State<SnaparaV2LocalPrivateVaultScreen> createState() =>
      _SnaparaV2LocalPrivateVaultScreenState();
}

class _SnaparaV2LocalPrivateVaultScreenState
    extends State<SnaparaV2LocalPrivateVaultScreen> {
  bool _biometricLock = true;
  bool _specExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: widget.onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.accentLime,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'LOCAL PRIVATE VAULT',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Zero-Knowledge Biometric Enclave',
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 22,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 46,
                      color: SnaparaTokens.accentLime,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'ENCRYPTED ON THIS DEVICE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: SnaparaTokens.accentLime.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: SnaparaTokens.accentLime.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Text(
                        'LOCKED & SEALED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: SnaparaTokens.accentLime,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'All biological telemetry stored offline only',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.fingerprint_rounded,
                      size: 22,
                      color: SnaparaTokens.accentLime,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Biometric Lock',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '(Face ID / Fingerprint)',
                            style: TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: _biometricLock,
                      activeThumbColor: SnaparaTokens.bgPure,
                      activeTrackColor: SnaparaTokens.accentLime,
                      onChanged: (v) => setState(() => _biometricLock = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onOpenMediaVault,
                child: const SnaparaGlassCard(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        size: 22,
                        color: SnaparaTokens.accentLime,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Encrypted Media Vault',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '24 Protected Photos & Models',
                              style: TextStyle(
                                fontSize: 11,
                                color: SnaparaTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: SnaparaTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _specExpanded = !_specExpanded),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'TECHNICAL ENCLAVE SPECIFICATION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            _specExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: SnaparaTokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                    if (_specExpanded) ...[
                      const SizedBox(height: 10),
                      const _SpecItem('SQLCipher AES-256 Encryption'),
                      const _SpecItem('libsodium Cryptography'),
                      const _SpecItem('Device-Bound Keystore'),
                      const _SpecItem('Zero Cloud Transmission'),
                    ],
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

class _SpecItem extends StatelessWidget {
  const _SpecItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: SnaparaTokens.surfaceBase,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SnaparaTokens.borderHairline),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: SnaparaTokens.textPrimary,
        ),
      ),
    );
  }
}
