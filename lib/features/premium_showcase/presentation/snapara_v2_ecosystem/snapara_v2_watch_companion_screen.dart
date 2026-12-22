import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';
import 'snapara_v2_ecosystem_flags.dart';

/// Snapara 2.0 — Screen 31: Wearable Watch Companion (watchOS / Wear OS).
/// Gated behind [SnaparaV2EcosystemFlags.wearableCompanionEnabled].
class SnaparaV2WatchCompanionScreen extends StatelessWidget {
  const SnaparaV2WatchCompanionScreen({
    this.flags = const SnaparaV2EcosystemFlags(),
    this.onQuickAction,
    this.onBack,
    super.key,
  });

  final SnaparaV2EcosystemFlags flags;
  final VoidCallback? onQuickAction;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    if (!flags.wearableCompanionEnabled) {
      return SnaparaV2FeatureGatedView(
        title: 'WATCH COMPANION',
        reason:
            'Wearable watchOS / Wear OS companion is gated off on phone-only builds.',
        onBack: onBack,
      );
    }

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(112, 112),
                            painter: const _WatchRingPainter(progress: 0.75),
                          ),
                          const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '75%',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: SnaparaTokens.textPrimary,
                                ),
                              ),
                              Text(
                                '14 Days',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: SnaparaTokens.accentSoft,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        Expanded(
                          child: _WatchMiniTile(label: 'HRV', value: '82 ms'),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: _WatchMiniTile(label: 'Posture', value: '94%'),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: _WatchMiniTile(label: 'Fuel', value: '1,840'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: SnaparaTokens.accentLime,
                          foregroundColor: SnaparaTokens.bgPure,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onQuickAction,
                        child: const Text(
                          'QUICK SCAN / LOG MEAL',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Synced with secure local phone enclave',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WatchMiniTile extends StatelessWidget {
  const _WatchMiniTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: SnaparaTokens.surfaceBase,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SnaparaTokens.borderHairline),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: SnaparaTokens.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: SnaparaTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchRingPainter extends CustomPainter {
  const _WatchRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SnaparaTokens.surfaceBase
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = SnaparaTokens.accentLime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _WatchRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
