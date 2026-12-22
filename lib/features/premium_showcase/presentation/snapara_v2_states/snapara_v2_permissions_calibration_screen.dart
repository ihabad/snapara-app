import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 17: Permissions & Calibration.
/// Camera permission prompt, privacy note, low-light/framing recovery guide,
/// and retry calibration CTA.
class SnaparaV2PermissionsCalibrationScreen extends StatelessWidget {
  const SnaparaV2PermissionsCalibrationScreen({
    this.onBack,
    this.onAllowCamera,
    this.onReviewPrivacy,
    this.onRetryCalibration,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onAllowCamera;
  final VoidCallback? onReviewPrivacy;
  final VoidCallback? onRetryCalibration;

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
              'CAMERA PERMISSION & GUIDE',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Calibration setup',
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
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Icon(
                        Icons.camera_outlined,
                        size: 38,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Camera Access Required',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Snapara requires camera access to analyze body posture and store encrypted check-ins. All processing happens 100% on this device in memory.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: SnaparaTokens.accentLime,
                          foregroundColor: SnaparaTokens.bgPure,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onAllowCamera,
                        child: const Text(
                          'ALLOW CAMERA ACCESS',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SnaparaTokens.textPrimary,
                          side: const BorderSide(
                            color: SnaparaTokens.borderHairline,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onReviewPrivacy,
                        child: const Text('Review Privacy Policy'),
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
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: Colors.amber,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Low Light or Framing Issue?',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _GuideTip(
                      'Ensure full-length standing view (6 ft distance)',
                    ),
                    const SizedBox(height: 6),
                    const _GuideTip(
                      'Face camera directly in bright ambient lighting',
                    ),
                    const SizedBox(height: 6),
                    const _GuideTip('Stand steady within alignment guides'),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SnaparaTokens.textPrimary,
                          side: BorderSide(
                            color: Colors.amber.withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onRetryCalibration,
                        child: const Text(
                          'RETRY CALIBRATION GUIDE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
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

class _GuideTip extends StatelessWidget {
  const _GuideTip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_rounded, size: 14, color: Colors.amber),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: SnaparaTokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
