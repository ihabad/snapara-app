import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 18: Pending & Loading States.
/// Skeleton loaders for MirrorSimulationService / AI simulation plus an
/// honest fail-closed "Store Billing Pending Deployment" card (disabled
/// upgrade CTA + "Restore Existing Purchases" action).
class SnaparaV2PendingLoadingScreen extends StatelessWidget {
  const SnaparaV2PendingLoadingScreen({
    this.progressPercent = 42,
    this.onBack,
    this.onRestorePurchases,
    super.key,
  });

  final int progressPercent;
  final VoidCallback? onBack;
  final VoidCallback? onRestorePurchases;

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
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'AI SIMULATION PENDING',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Processing on-device telemetry',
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: SnaparaTokens.surfaceElevated,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: SnaparaTokens.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(height: 6),
                              FractionallySizedBox(
                                widthFactor: 0.65,
                                child: Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: SnaparaTokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 84,
                      decoration: BoxDecoration(
                        color: SnaparaTokens.surfaceBase,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: SnaparaTokens.accentLime,
                          backgroundColor: SnaparaTokens.surfaceElevated,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Analyzing 3D Volumetric Posture...\n$progressPercent% completed',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Running on-device edge AI inference. Zero data transmitted.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1810),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Store Billing Pending Deployment',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.amber,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Google Play billing and remote credit packs are currently in internal sandbox testing. Purchases will unlock upon final store deployment.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 44,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          disabledBackgroundColor: SnaparaTokens.surfaceCard,
                          disabledForegroundColor: SnaparaTokens.textMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: null,
                        icon: const Icon(Icons.lock_outline_rounded, size: 16),
                        label: const Text(
                          'PRO UPGRADE TEMPORARILY DISABLED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onRestorePurchases,
                      child: const Text(
                        'Restore Existing Purchases',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber,
                        ),
                      ),
                    ),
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
