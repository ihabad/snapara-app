import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

enum SnaparaV2CaptureAngle { front, side, back }

/// Snapara 2.0 — Screen 07: AI Capture.
/// Full-bleed camera viewfinder preview, "On-Device Enclave · Zero Cloud
/// Upload" badge, subtle lime-green pose alignment guide, distance/lighting/
/// pose status pills, Front/Side/Back selector, and single shutter CTA.
class SnaparaV2AiCaptureScreen extends StatefulWidget {
  const SnaparaV2AiCaptureScreen({
    this.onBack,
    this.onCaptureComplete,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onCaptureComplete;

  @override
  State<SnaparaV2AiCaptureScreen> createState() =>
      _SnaparaV2AiCaptureScreenState();
}

class _SnaparaV2AiCaptureScreenState extends State<SnaparaV2AiCaptureScreen> {
  SnaparaV2CaptureAngle _angle = SnaparaV2CaptureAngle.front;
  bool _flashEnabled = false;

  String get _angleTitle => switch (_angle) {
    SnaparaV2CaptureAngle.front => 'FRONT POSE',
    SnaparaV2CaptureAngle.side => 'SIDE POSE',
    SnaparaV2CaptureAngle.back => 'BACK POSE',
  };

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
        title: Text(
          _angleTitle,
          style: const TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: SnaparaTokens.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _flashEnabled ? 'Disable flash' : 'Enable flash',
            icon: Icon(
              _flashEnabled ? Icons.wb_sunny_rounded : Icons.wb_sunny_outlined,
              size: 20,
              color: _flashEnabled
                  ? SnaparaTokens.accentLime
                  : SnaparaTokens.textMuted,
            ),
            onPressed: () => setState(() => _flashEnabled = !_flashEnabled),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: SnaparaTokens.surfaceBase,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SnaparaTokens.borderHairline),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _PoseGuidePainter()),
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: SnaparaTokens.bgPure.withValues(
                                alpha: 0.78,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: SnaparaTokens.accentLime.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 13,
                                  color: SnaparaTokens.accentLime,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'On-Device Enclave · Zero Cloud Upload',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: SnaparaTokens.accentSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 12,
                        top: 110,
                        child: _TelemetryBadge(
                          title: 'Distance:',
                          value: '6 ft · Optimal',
                        ),
                      ),
                      const Positioned(
                        right: 12,
                        top: 84,
                        child: _TelemetryBadge(
                          title: 'Pose:',
                          value: 'Aligned',
                        ),
                      ),
                      const Positioned(
                        left: 12,
                        bottom: 18,
                        child: _TelemetryBadge(
                          title: 'Lighting:',
                          value: 'Optimal',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SnaparaTokens.borderHairline),
                    ),
                    child: const Icon(
                      Icons.accessibility_new_rounded,
                      size: 20,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onCaptureComplete,
                    child: Semantics(
                      button: true,
                      label: 'Capture pose photo',
                      child: Container(
                        width: 68,
                        height: 68,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SnaparaTokens.accentLime,
                            width: 3,
                          ),
                        ),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: SnaparaTokens.textPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    icon: const Icon(
                      Icons.cameraswitch_outlined,
                      color: SnaparaTokens.textPrimary,
                    ),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _AngleChip(
                  label: 'FRONT',
                  selected: _angle == SnaparaV2CaptureAngle.front,
                  onTap: () =>
                      setState(() => _angle = SnaparaV2CaptureAngle.front),
                ),
                const SizedBox(width: 14),
                _AngleChip(
                  label: 'SIDE',
                  selected: _angle == SnaparaV2CaptureAngle.side,
                  onTap: () =>
                      setState(() => _angle = SnaparaV2CaptureAngle.side),
                ),
                const SizedBox(width: 14),
                _AngleChip(
                  label: 'BACK',
                  selected: _angle == SnaparaV2CaptureAngle.back,
                  onTap: () =>
                      setState(() => _angle = SnaparaV2CaptureAngle.back),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _TelemetryBadge extends StatelessWidget {
  const _TelemetryBadge({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SnaparaTokens.bgPure.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SnaparaTokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: SnaparaTokens.textMuted,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: SnaparaTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AngleChip extends StatelessWidget {
  const _AngleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: selected
                ? SnaparaTokens.accentLime
                : SnaparaTokens.textMuted,
          ),
        ),
      ),
    );
  }
}

class _PoseGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cornerPaint = Paint()
      ..color = SnaparaTokens.accentLime.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    const pad = 20.0;
    const len = 24.0;
    // Top-left
    canvas.drawLine(
      const Offset(pad, pad),
      const Offset(pad + len, pad),
      cornerPaint,
    );
    canvas.drawLine(
      const Offset(pad, pad),
      const Offset(pad, pad + len),
      cornerPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(size.width - pad, pad),
      Offset(size.width - pad - len, pad),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - pad, pad),
      Offset(size.width - pad, pad + len),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(pad, size.height - pad),
      Offset(pad + len, size.height - pad),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(pad, size.height - pad),
      Offset(pad, size.height - pad - len),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - pad, size.height - pad),
      Offset(size.width - pad - len, size.height - pad),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - pad, size.height - pad),
      Offset(size.width - pad, size.height - pad - len),
      cornerPaint,
    );

    // Subtle lime alignment skeleton
    final skeletonPaint = Paint()
      ..color = SnaparaTokens.accentLime.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final jointPaint = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final headY = size.height * 0.22;
    final shoulderY = size.height * 0.34;
    final hipY = size.height * 0.56;
    final ankleY = size.height * 0.84;

    canvas.drawCircle(Offset(cx, headY), 18, skeletonPaint);
    canvas.drawLine(
      Offset(cx - 44, shoulderY),
      Offset(cx + 44, shoulderY),
      skeletonPaint,
    );
    canvas.drawLine(
      Offset(cx, shoulderY),
      Offset(cx, hipY),
      skeletonPaint,
    );
    canvas.drawLine(
      Offset(cx - 28, hipY),
      Offset(cx + 28, hipY),
      skeletonPaint,
    );
    canvas.drawLine(
      Offset(cx - 24, hipY),
      Offset(cx - 26, ankleY),
      skeletonPaint,
    );
    canvas.drawLine(
      Offset(cx + 24, hipY),
      Offset(cx + 26, ankleY),
      skeletonPaint,
    );

    for (final pt in [
      Offset(cx - 44, shoulderY),
      Offset(cx + 44, shoulderY),
      Offset(cx - 24, hipY),
      Offset(cx + 24, hipY),
      Offset(cx - 26, ankleY),
      Offset(cx + 26, ankleY),
    ]) {
      canvas.drawCircle(pt, 4, jointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
