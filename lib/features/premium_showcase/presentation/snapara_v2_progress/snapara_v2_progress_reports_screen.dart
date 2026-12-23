import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 11: Progress & Reports.
/// Bio-Score trend chart, body composition delta bars, and vertical verified
/// check-in timeline inside the 4-tab shell (Today, Capture, Fuel, Progress).
class SnaparaV2ProgressReportsScreen extends StatelessWidget {
  const SnaparaV2ProgressReportsScreen({
    this.onBack,
    super.key,
  });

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
                  color: SnaparaTokens.accentLime,
                ),
                onPressed: onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PROGRESS & REPORTS',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Bio-Telemetry & Timeline',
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BIO-SCORE TREND',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Bio-Score: 92/100',
                          style: TextStyle(
                            fontSize: 12,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                        Text(
                          '· Progress: +14.2%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.accentLime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 110,
                      width: double.infinity,
                      child: CustomPaint(painter: _BioScoreTrendPainter()),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Oct',
                          style: TextStyle(
                            fontSize: 10,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                        Text(
                          'Nov',
                          style: TextStyle(
                            fontSize: 10,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                        Text(
                          'Dec',
                          style: TextStyle(
                            fontSize: 10,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                      ],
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
                      'BODY COMPOSITION DELTA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: CustomPaint(painter: _DeltaBarsPainter()),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lean Mass: +4.2 kg',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: SnaparaTokens.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Fat Volume: -6.1%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: SnaparaTokens.accentSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                      'VERIFIED CHECK-IN TIMELINE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    SizedBox(height: 12),
                    _TimelineRow(
                      date: 'Dec 21',
                      label: 'Photo Check-In #24',
                      isLast: false,
                    ),
                    _TimelineRow(
                      date: 'Dec 14',
                      label: 'AI Simulation #23',
                      isLast: false,
                    ),
                    _TimelineRow(
                      date: 'Dec 07',
                      label: 'Macro Audit',
                      isLast: true,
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

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.date,
    required this.label,
    required this.isLast,
  });

  final String date;
  final String label;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: SnaparaTokens.accentLime,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$date · $label',
              style: const TextStyle(
                fontSize: 13,
                color: SnaparaTokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BioScoreTrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = SnaparaTokens.borderHairline
      ..strokeWidth = 0.7;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final linePaint = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.88)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.42,
        size.width * 0.40,
        size.height * 0.72,
        size.width * 0.62,
        size.height * 0.35,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.18,
        size.width * 0.90,
        size.height * 0.28,
        size.width,
        size.height * 0.12,
      );
    canvas.drawPath(path, linePaint);
    canvas.drawCircle(
      Offset(size.width, size.height * 0.12),
      4.5,
      Paint()..color = SnaparaTokens.accentLime,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DeltaBarsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const heights = [0.45, 0.62, 0.78, 0.85, 0.55, 0.70, 0.92];
    final barWidth = (size.width / heights.length) * 0.55;
    final gap = size.width / heights.length;
    final paint = Paint()..color = SnaparaTokens.accentLime;

    for (var i = 0; i < heights.length; i++) {
      final h = size.height * heights[i];
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * gap, size.height - h, barWidth, h),
        const Radius.circular(3),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
