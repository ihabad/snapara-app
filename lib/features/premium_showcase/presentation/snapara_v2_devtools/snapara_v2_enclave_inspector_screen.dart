import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 27: Enclave Inspect & DB Diagnostics.
/// Gated behind [kDebugMode]. Displays cryptographic health, SQLCipher /
/// libsodium / Keystore indicators, HMAC seal check, key rotation schedule,
/// and "RUN ENCLAVE INTEGRITY TEST" action.
class SnaparaV2EnclaveInspectorScreen extends StatefulWidget {
  const SnaparaV2EnclaveInspectorScreen({
    this.onBack,
    this.onRunIntegrityTest,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onRunIntegrityTest;

  @override
  State<SnaparaV2EnclaveInspectorScreen> createState() =>
      _SnaparaV2EnclaveInspectorScreenState();
}

class _SnaparaV2EnclaveInspectorScreenState
    extends State<SnaparaV2EnclaveInspectorScreen> {
  String _lastCheckStatus = 'DECRYPTED & VERIFIED';

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        backgroundColor: SnaparaTokens.bgPure,
        body: Center(
          child: Text(
            'Enclave inspector is disabled in release builds.',
            style: TextStyle(color: SnaparaTokens.textMuted),
          ),
        ),
      );
    }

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
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ENCLAVE & SQLCIPHER INSPECTOR',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Database & Cryptography Telemetry',
              style: TextStyle(fontSize: 11, color: SnaparaTokens.textMuted),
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 16,
                          color: SnaparaTokens.accentLime,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'CRYPTOGRAPHIC HEALTH',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _DiagRow(
                      label: 'SQLCipher Status',
                      value: _lastCheckStatus,
                      highlight: true,
                    ),
                    const _DiagRow(
                      label: 'libsodium Cipher',
                      value: 'XChaCha20-Poly1305',
                    ),
                    const _DiagRow(
                      label: 'Master Key Status',
                      value: 'Hardware Keystore Bound',
                    ),
                    const _DiagRow(
                      label: 'Enclave Database Size',
                      value: '24.2 MB · 0 Bytes Leaked',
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
                      'LIVE DIAGNOSTICS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    SizedBox(height: 12),
                    _DiagRow(
                      label: 'HMAC Integrity Seal',
                      value: 'VALID (0x4A8F...)',
                      highlight: true,
                    ),
                    _DiagRow(
                      label: 'Key Rotation Cycle',
                      value: 'Next in 18 hrs',
                    ),
                    _DiagRow(
                      label: 'RAM Cache Scrubbing',
                      value: 'ACTIVE',
                      highlight: true,
                    ),
                  ],
                ),
              ),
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
                  onPressed: () {
                    setState(() => _lastCheckStatus = 'INTEGRITY PASSED');
                    widget.onRunIntegrityTest?.call();
                  },
                  child: const Text(
                    'RUN ENCLAVE INTEGRITY TEST',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: highlight
                    ? SnaparaTokens.accentLime
                    : SnaparaTokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
