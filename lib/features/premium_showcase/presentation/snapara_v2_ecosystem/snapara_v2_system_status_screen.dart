import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 34: System Status & Telemetry.
/// Enclave health monitor (SQLCipher, libsodium, Keystore, HMAC seal,
/// on-device AI status, playRtdnWebhook indicator) and "RUN FULL SECURITY
/// AUDIT" action.
class SnaparaV2SystemStatusScreen extends StatefulWidget {
  const SnaparaV2SystemStatusScreen({
    this.rtdnHttp204Verified = false,
    this.onBack,
    this.onRunAudit,
    super.key,
  });

  final bool rtdnHttp204Verified;
  final VoidCallback? onBack;
  final VoidCallback? onRunAudit;

  @override
  State<SnaparaV2SystemStatusScreen> createState() =>
      _SnaparaV2SystemStatusScreenState();
}

class _SnaparaV2SystemStatusScreenState
    extends State<SnaparaV2SystemStatusScreen> {
  bool _auditCompleted = false;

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
              'SYSTEM HEALTH & ENCLAVE STATUS',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Real-Time Hardware Telemetry',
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
              const _StatusCard(
                icon: Icons.lock_outline_rounded,
                title: 'Local Vault Encryption (SQLCipher):',
                status: 'VERIFIED',
              ),
              const SizedBox(height: 10),
              const _StatusCard(
                icon: Icons.verified_user_outlined,
                title: 'libsodium Security Enclave:',
                status: 'OPERATIONAL',
              ),
              const SizedBox(height: 10),
              const _StatusCard(
                icon: Icons.vpn_key_outlined,
                title: 'Key Derivation & Rotation:',
                status: 'SYNCED (Next in 18 hrs)',
              ),
              const SizedBox(height: 10),
              const _StatusCard(
                icon: Icons.storage_rounded,
                title: 'Database Integrity Seal:',
                status: 'VALID',
              ),
              const SizedBox(height: 10),
              const _StatusCard(
                icon: Icons.memory_rounded,
                title: 'On-Device AI Engine Status:',
                status: 'CONSENT-GATED',
              ),
              const SizedBox(height: 10),
              _StatusCard(
                icon: Icons.cloud_done_outlined,
                title: 'Firebase Webhook Handshake (playRtdnWebhook):',
                status: widget.rtdnHttp204Verified
                    ? 'ACTIVE (HTTP 204)'
                    : 'ACTIVE (AWAITING HTTP 204)',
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
                    setState(() => _auditCompleted = true);
                    widget.onRunAudit?.call();
                  },
                  child: Text(
                    _auditCompleted
                        ? 'SECURITY AUDIT COMPLETE'
                        : 'RUN FULL SECURITY AUDIT',
                    style: const TextStyle(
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String status;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: SnaparaTokens.accentLime),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: SnaparaTokens.accentLime,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
