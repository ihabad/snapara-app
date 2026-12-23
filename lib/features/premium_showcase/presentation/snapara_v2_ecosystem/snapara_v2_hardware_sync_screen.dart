import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';
import 'snapara_v2_ecosystem_flags.dart';

/// Snapara 2.0 — Screen 35: Hardware Sync & Export.
/// Gated behind [SnaparaV2EcosystemFlags.p2pHardwareSyncEnabled].
class SnaparaV2HardwareSyncScreen extends StatelessWidget {
  const SnaparaV2HardwareSyncScreen({
    this.flags = const SnaparaV2EcosystemFlags(),
    this.transferProgress = 0.84,
    this.onBack,
    this.onInitiateExport,
    this.onManageDevices,
    super.key,
  });

  final SnaparaV2EcosystemFlags flags;
  final double transferProgress;
  final VoidCallback? onBack;
  final VoidCallback? onInitiateExport;
  final VoidCallback? onManageDevices;

  @override
  Widget build(BuildContext context) {
    if (!flags.p2pHardwareSyncEnabled) {
      return SnaparaV2FeatureGatedView(
        title: 'HARDWARE SYNC & EXPORT',
        reason:
            'Local peer-to-peer hardware sync is gated off on phone-only builds.',
        onBack: onBack,
      );
    }

    final pct = (transferProgress.clamp(0.0, 1.0) * 100).round();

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
              'HARDWARE SYNC & LOCAL EXPORT',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Secure Device-to-Device Bridge',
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
                padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.smartphone_rounded,
                          size: 34,
                          color: SnaparaTokens.textPrimary,
                        ),
                        SizedBox(width: 14),
                        Icon(
                          Icons.sync_alt_rounded,
                          size: 28,
                          color: SnaparaTokens.accentLime,
                        ),
                        SizedBox(width: 14),
                        Icon(
                          Icons.tablet_mac_rounded,
                          size: 36,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ],
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Direct Local Peer-to-Peer Transfer\n(No Cloud Transit)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Syncing Local Enclave Vault to Tablet / Watch',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$pct% Transferred',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: transferProgress.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: SnaparaTokens.surfaceBase,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          SnaparaTokens.accentLime,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Connection: Secure Local Wi-Fi / Bluetooth Enclave Bridge',
                      style: TextStyle(
                        fontSize: 11,
                        color: SnaparaTokens.textMuted,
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
                  onPressed: onInitiateExport,
                  child: const Text(
                    'INITIATE SECURE LOCAL EXPORT',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 46,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SnaparaTokens.textPrimary,
                    side: const BorderSide(color: SnaparaTokens.borderHairline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onManageDevices,
                  child: const Text(
                    'Manage Connected Devices',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
