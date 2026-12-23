import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 15 — Snapara 2.0 Smart Capture.
///
/// Guided capture viewfinder with `X`, framing switcher (`Front`, `Side`,
/// `Back`), timer icon, compact status pills (`Lighting Good`, `Pose Aligned`,
/// `Distance Good`), corner framing brackets, translucent ghost guide,
/// `Match your previous framing` hint, and bottom shutter + flip controls.
class V2SmartCaptureScreen extends StatefulWidget {
  const V2SmartCaptureScreen({
    this.onCapture,
    super.key,
  });

  final ValueChanged<String>? onCapture;

  @override
  State<V2SmartCaptureScreen> createState() => _V2SmartCaptureScreenState();
}

class _V2SmartCaptureScreenState extends State<V2SmartCaptureScreen> {
  int _selectedFraming = 0; // 0: Front, 1: Side, 2: Back
  bool _timerEnabled = false;
  bool _frontCamera = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final framings = [
      s.v2CaptureFrameFront,
      s.v2CaptureFrameSide,
      s.v2CaptureFrameBack,
    ];

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaV2Space.lg,
                vertical: SnaparaV2Space.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.emptyMirror);
                          }
                        },
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < framings.length; i++)
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedFraming = i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == _selectedFraming
                                        ? SnaparaV2Colors.lime
                                        : Colors.transparent,
                                    borderRadius: SnaparaV2Radius.pill,
                                  ),
                                  child: Text(
                                    framings[i],
                                    style: TextStyle(
                                      color: i == _selectedFraming
                                          ? SnaparaV2Colors.onLime
                                          : SnaparaV2Colors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: i == _selectedFraming
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      SnaparaV2CircleIconButton(
                        icon: _timerEnabled
                            ? Icons.timer_3_rounded
                            : Icons.timer_outlined,
                        tooltip: 'Timer',
                        onPressed: () =>
                            setState(() => _timerEnabled = !_timerEnabled),
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _StatusPill(label: s.v2CaptureStatusLightingGood),
                      _StatusPill(label: s.v2CaptureStatusPoseAligned),
                      _StatusPill(label: s.v2CaptureStatusDistanceGood),
                    ],
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.obsidian,
                        borderRadius: SnaparaV2Radius.card,
                        border: Border.all(color: SnaparaV2Colors.hairline),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const CustomPaint(painter: _CaptureGuidePainter()),
                          Align(
                            alignment: const Alignment(0, -0.45),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: SnaparaV2Colors.canvas.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: SnaparaV2Radius.pill,
                                border: Border.all(
                                  color: SnaparaV2Colors.hairline,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  s.v2CaptureGhostLabel,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Text(
                    s.v2CaptureMatchFramingHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.control,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: const Icon(
                          Icons.accessibility_new_rounded,
                          color: SnaparaV2Colors.textMuted,
                          size: 20,
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Capture',
                        child: GestureDetector(
                          onTap: () {
                            final mode = framings[_selectedFraming];
                            if (widget.onCapture != null) {
                              widget.onCapture!(mode);
                            } else {
                              context.go(
                                SnaparaV2Routes.capturePreviewProofSeal,
                              );
                            }
                          },
                          child: Container(
                            width: 68,
                            height: 68,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: SnaparaV2Colors.lime,
                                width: 3,
                              ),
                            ),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: SnaparaV2Colors.textPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SnaparaV2CircleIconButton(
                        icon: Icons.flip_camera_ios_outlined,
                        tooltip: _frontCamera ? 'Rear camera' : 'Front camera',
                        onPressed: () =>
                            setState(() => _frontCamera = !_frontCamera),
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaV2Space.sm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SnaparaV2Colors.surfaceElevated,
        borderRadius: SnaparaV2Radius.pill,
        border: Border.all(color: SnaparaV2Colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: SnaparaV2Colors.lime,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptureGuidePainter extends CustomPainter {
  const _CaptureGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bracketPaint = Paint()
      ..color = SnaparaV2Colors.textMuted.withValues(alpha: 0.45)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    const inset = 18.0;
    const len = 24.0;
    // Top-left
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + len, inset),
      bracketPaint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset, inset + len),
      bracketPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset - len, inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset, inset + len),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset + len, size.height - inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset, size.height - inset - len),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset - len, size.height - inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset),
      Offset(size.width - inset, size.height - inset - len),
      bracketPaint,
    );

    // Subtle horizontal level line
    final levelPaint = Paint()
      ..color = SnaparaV2Colors.textMuted.withValues(alpha: 0.28)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(inset + 12, size.height * 0.52),
      Offset(size.width - inset - 12, size.height * 0.52),
      levelPaint,
    );

    // Translucent ghost silhouette outline
    final ghostPaint = Paint()
      ..color = SnaparaV2Colors.textPrimary.withValues(alpha: 0.35)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final cx = size.width * 0.5;
    final topY = size.height * 0.18;
    final bottomY = size.height * 0.84;
    final h = bottomY - topY;
    final headR = h * 0.08;
    canvas.drawCircle(Offset(cx, topY + headR), headR, ghostPaint);

    final path = Path()
      ..moveTo(cx - h * 0.15, topY + headR * 2.4)
      ..quadraticBezierTo(cx, topY + headR * 2.1, cx + h * 0.15, topY + headR * 2.4)
      ..lineTo(cx + h * 0.1, topY + h * 0.48)
      ..lineTo(cx + h * 0.12, topY + h * 0.58)
      ..lineTo(cx + h * 0.08, bottomY)
      ..lineTo(cx + h * 0.02, bottomY)
      ..lineTo(cx, topY + h * 0.62)
      ..lineTo(cx - h * 0.02, bottomY)
      ..lineTo(cx - h * 0.08, bottomY)
      ..lineTo(cx - h * 0.12, topY + h * 0.58)
      ..lineTo(cx - h * 0.1, topY + h * 0.48)
      ..close();
    canvas.drawPath(path, ghostPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
