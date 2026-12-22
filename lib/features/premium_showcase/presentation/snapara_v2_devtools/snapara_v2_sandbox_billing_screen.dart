import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 28: Sandbox Billing & RTDN Testbed.
/// Strictly gated behind [kDebugMode]. Keeps real PendingBillingRepository /
/// PendingRemoteCreditsRepository and playRtdnWebhook contracts fail-closed.
class SnaparaV2SandboxBillingScreen extends StatefulWidget {
  const SnaparaV2SandboxBillingScreen({
    this.onBack,
    this.onForceReceiptSync,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onForceReceiptSync;

  @override
  State<SnaparaV2SandboxBillingScreen> createState() =>
      _SnaparaV2SandboxBillingScreenState();
}

class _SnaparaV2SandboxBillingScreenState
    extends State<SnaparaV2SandboxBillingScreen> {
  String _lastEvent = 'No sandbox event triggered yet';

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        backgroundColor: SnaparaTokens.bgPure,
        body: Center(
          child: Text(
            'Sandbox billing testbed is disabled in release builds.',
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
              'PLAY STORE SANDBOX & RTDN',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Billing & Webhook Verification',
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
              const SnaparaGlassCard(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GOOGLE PLAY BILLING TESTBED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.accentLime,
                      ),
                    ),
                    SizedBox(height: 12),
                    _KvRow('Environment', 'INTERNAL TEST SANDBOX'),
                    _KvRow('Entitlement Status', 'FREE (FAIL-CLOSED)'),
                    _KvRow('Pending Billing Repo', 'PENDING_STORE_DEPLOYMENT'),
                    _KvRow(
                      'playRtdnWebhook',
                      'playrtdnwebhook-00002-xij (AWAITING 204)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'TEST ACTIONS (DEBUG ONLY)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ActionTile(
                      label: r'Simulate Test Purchase: Annual Pro ($99.99)',
                      onPressed: () => setState(
                        () => _lastEvent =
                            'Sandbox Annual Pro simulated (local only; real entitlement unchanged)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ActionTile(
                      label: r'Simulate Test Credit Pack: 500 Credits ($1.99)',
                      onPressed: () => setState(
                        () => _lastEvent =
                            'Sandbox 500-credit pack simulated (PendingRemoteCreditsRepository intact)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ActionTile(
                      label: 'Trigger Mock RTDN Webhook Event',
                      onPressed: () => setState(
                        () => _lastEvent =
                            'Mock RTDN queued locally; real HTTP 204 requires Play Console test',
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ActionTile(
                      label: 'Simulate Purchase Decline / Expired',
                      onPressed: () => setState(
                        () => _lastEvent = 'Simulated expired/declined state',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _lastEvent,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                  onPressed: widget.onForceReceiptSync,
                  child: const Text(
                    'FORCE RECEIPT SYNC',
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

class _KvRow extends StatelessWidget {
  const _KvRow(this.k, this.v);

  final String k;
  final String v;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              k,
              style: const TextStyle(
                fontSize: 12,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: SnaparaTokens.textPrimary,
          side: const BorderSide(color: SnaparaTokens.borderHairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}
