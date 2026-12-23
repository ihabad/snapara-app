import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Capability and feature flags for Snapara 2.0 Part 7 cross-device surfaces.
/// All flags default to `false` so phone-only production builds do not expose
/// unimplemented wearable, tablet, hardware-seed, or P2P export flows.
class SnaparaV2EcosystemFlags {
  const SnaparaV2EcosystemFlags({
    this.wearableCompanionEnabled = false,
    this.tabletWorkspaceEnabled = false,
    this.hardwareRecoverySeedEnabled = false,
    this.p2pHardwareSyncEnabled = false,
  });

  final bool wearableCompanionEnabled;
  final bool tabletWorkspaceEnabled;
  final bool hardwareRecoverySeedEnabled;
  final bool p2pHardwareSyncEnabled;
}

class SnaparaV2FeatureGatedView extends StatelessWidget {
  const SnaparaV2FeatureGatedView({
    required this.title,
    required this.reason,
    this.onBack,
    super.key,
  });

  final String title;
  final String reason;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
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
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SnaparaGlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 32,
                  color: SnaparaTokens.accentLime,
                ),
                const SizedBox(height: 12),
                Text(
                  reason,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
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
