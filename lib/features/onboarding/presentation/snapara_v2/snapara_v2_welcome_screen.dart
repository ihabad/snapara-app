import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../premium_showcase/presentation/snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 01: Welcome.
/// OLED dark surface, Snapara logo, "Private Health Intelligence" headline,
/// quiet "On-Device Only" pill, waveform + silhouette telemetry card,
/// lime-green (#B6FF00) "GET STARTED" CTA, subtle "Sign In to existing account"
/// link, and "Operated by Flashframe Management LLC." footer.
class SnaparaV2WelcomeScreen extends StatelessWidget {
  const SnaparaV2WelcomeScreen({
    required this.onGetStarted,
    required this.onSignIn,
    super.key,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const Center(child: _SnaparaHexLogo(size: 48)),
              const SizedBox(height: 10),
              const Text(
                'SNAPARA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3.2,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Private Health\nIntelligence',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 30,
                  height: 1.12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'On-device biometric vault & body telemetry',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: SnaparaTokens.accentLime.withValues(alpha: 0.32),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: SnaparaTokens.accentLime,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'On-Device Only',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.accentSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SizedBox(
                      height: 136,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _TelemetryWavePainter(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'SQLCipher + libsodium local encryption',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onGetStarted,
                  child: const Text(
                    'GET STARTED',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: onSignIn,
                child: const Text(
                  'Sign In to existing account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: SnaparaTokens.accentSoft,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Operated by Flashframe Management LLC.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SnaparaHexLogo extends StatelessWidget {
  const _SnaparaHexLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: SnaparaTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: SnaparaTokens.accentLime.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: const Icon(
        Icons.hexagon_outlined,
        size: 28,
        color: SnaparaTokens.accentLime,
      ),
    );
  }
}

class _TelemetryWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = SnaparaTokens.borderHairline
      ..strokeWidth = 0.7;

    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final wavePaint = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final glowPaint = Paint()
      ..color = SnaparaTokens.accentLime.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final midY = size.height * 0.54;
    final path = Path()..moveTo(0, midY);
    final points = <Offset>[
      Offset(size.width * 0.14, midY),
      Offset(size.width * 0.20, midY - 12),
      Offset(size.width * 0.26, midY + 14),
      Offset(size.width * 0.34, midY - 40),
      Offset(size.width * 0.41, midY + 34),
      Offset(size.width * 0.48, midY - 18),
      Offset(size.width * 0.55, midY + 8),
      Offset(size.width * 0.68, midY),
      Offset(size.width * 0.76, midY - 10),
      Offset(size.width * 0.84, midY + 6),
      Offset(size.width, midY),
    ];
    for (final pt in points) {
      path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, wavePaint);

    // Subtle body telemetry outline on the right
    final figurePaint = Paint()
      ..color = SnaparaTokens.accentSoft.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final cx = size.width * 0.84;
    canvas.drawCircle(Offset(cx, size.height * 0.24), 10, figurePaint);
    final torso = Path()
      ..moveTo(cx - 14, size.height * 0.40)
      ..quadraticBezierTo(cx, size.height * 0.34, cx + 14, size.height * 0.40)
      ..lineTo(cx + 10, size.height * 0.78)
      ..lineTo(cx - 10, size.height * 0.78)
      ..close();
    canvas.drawPath(torso, figurePaint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, size.height * 0.54), radius: 28),
      -math.pi / 3,
      math.pi * 0.66,
      false,
      gridPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
