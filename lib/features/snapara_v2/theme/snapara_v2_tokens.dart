import 'package:material_ui/material_ui.dart';

/// Snapara 2.0 minimalist dark design tokens.
///
/// Palette:
/// - Deep black `#000000`, obsidian `#0B0F12`
/// - Charcoal cards `#121212` / `#171C20`
/// - Crisp white `#FFFFFF`, muted `#9CA3AF` / `#A1A7B3`
/// - Lime-green accents `#B6FF00` / `#BBFA65`
abstract final class SnaparaV2Colors {
  static const Color canvas = Color(0xFF000000);
  static const Color obsidian = Color(0xFF0B0F12);
  static const Color surface = Color(0xFF121212);
  static const Color surfaceElevated = Color(0xFF171C20);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA1A7B3);
  static const Color textMuted = Color(0xFF9CA3AF);

  static const Color lime = Color(0xFFB6FF00);
  static const Color limeSoft = Color(0xFFBBFA65);
  static const Color onLime = Color(0xFF000000);

  static const Color hairline = Color(0x1FFFFFFF);
  static const Color error = Color(0xFFFF5A5F);
}

abstract final class SnaparaV2Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double gutter = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double minTarget = 48;
  static const double maxContentWidth = 460;
}

abstract final class SnaparaV2Radius {
  static const BorderRadius control = BorderRadius.all(Radius.circular(12));
  static const BorderRadius card = BorderRadius.all(Radius.circular(16));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
}

/// Shared minimalist dark scaffold for Snapara 2.0 Part 01 entry screens.
class SnaparaV2EntryScaffold extends StatelessWidget {
  const SnaparaV2EntryScaffold({
    required this.body,
    this.topBar,
    this.bottomBar,
    this.backgroundColor = SnaparaV2Colors.canvas,
    super.key,
  });

  final Widget? topBar;
  final Widget body;
  final Widget? bottomBar;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?topBar,
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaV2Space.gutter,
                      vertical: SnaparaV2Space.sm,
                    ),
                    child: body,
                  ),
                ),
                if (bottomBar != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: bottomBar!,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Elevated dark card surface for Snapara 2.0.
class SnaparaV2Card extends StatelessWidget {
  const SnaparaV2Card({
    required this.child,
    this.padding = const EdgeInsets.all(SnaparaV2Space.lg),
    this.color = SnaparaV2Colors.surface,
    this.borderColor = SnaparaV2Colors.hairline,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaV2Radius.card,
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// High-contrast lime primary action button (`#B6FF00` fill, `#000000` ink).
class SnaparaV2PrimaryButton extends StatelessWidget {
  const SnaparaV2PrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.pill = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: SnaparaV2Colors.lime,
          foregroundColor: SnaparaV2Colors.onLime,
          disabledBackgroundColor: SnaparaV2Colors.surfaceElevated,
          disabledForegroundColor: SnaparaV2Colors.textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: pill ? SnaparaV2Radius.pill : SnaparaV2Radius.control,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
        child: loading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: SnaparaV2Colors.onLime,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: SnaparaV2Space.sm),
                  ],
                  Flexible(
                    child: Text(label, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Circular dark icon button used for top-left Close (`X`) and Back (`<-`).
class SnaparaV2CircleIconButton extends StatelessWidget {
  const SnaparaV2CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: SnaparaV2Colors.surfaceElevated,
        foregroundColor: SnaparaV2Colors.textPrimary,
        minimumSize: const Size(40, 40),
        side: const BorderSide(color: SnaparaV2Colors.hairline),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

/// Shared Part 02 header: back chevron (`<`) and optional slim dark/lime
/// progress bar across the top.
class SnaparaV2StepHeader extends StatelessWidget {
  const SnaparaV2StepHeader({
    required this.onBack,
    this.progress,
    super.key,
  });

  final VoidCallback? onBack;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SnaparaV2Space.gutter,
        SnaparaV2Space.sm,
        SnaparaV2Space.gutter,
        SnaparaV2Space.sm,
      ),
      child: Row(
        children: [
          SnaparaV2CircleIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
          ),
          if (progress != null) ...[
            const SizedBox(width: SnaparaV2Space.md),
            Expanded(
              child: ClipRRect(
                borderRadius: SnaparaV2Radius.pill,
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: SnaparaV2Colors.surfaceElevated,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    SnaparaV2Colors.lime,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact lime/muted page indicator dots.
class SnaparaV2PageDots extends StatelessWidget {
  const SnaparaV2PageDots({
    required this.count,
    required this.activeIndex,
    super.key,
  });

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: i == activeIndex ? 14 : 5,
            height: 5,
            decoration: BoxDecoration(
              color: i == activeIndex
                  ? SnaparaV2Colors.lime
                  : SnaparaV2Colors.textMuted.withValues(alpha: 0.35),
              borderRadius: SnaparaV2Radius.pill,
            ),
          ),
          if (i < count - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// 5-figure silhouette/timeline hero graphic matching `SNAPARA_2.0_Part_01.jpg`.
class SnaparaV2TimelineHero extends StatelessWidget {
  const SnaparaV2TimelineHero({
    this.height = 196,
    this.caption,
    super.key,
  });

  final double height;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: SnaparaV2Radius.card,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: SnaparaV2Colors.obsidian,
          borderRadius: SnaparaV2Radius.card,
          border: Border.all(color: SnaparaV2Colors.hairline),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _TimelineSilhouettePainter()),
            if (caption != null)
              Positioned(
                left: SnaparaV2Space.md,
                bottom: SnaparaV2Space.md,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: SnaparaV2Colors.canvas.withValues(alpha: 0.72),
                    borderRadius: SnaparaV2Radius.pill,
                    border: Border.all(color: SnaparaV2Colors.hairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.compare_outlined,
                          size: 13,
                          color: SnaparaV2Colors.limeSoft,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          caption!,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineSilhouettePainter extends CustomPainter {
  const _TimelineSilhouettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF040608), Color(0xFF0D1114), Color(0xFF060809)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final floorY = size.height * 0.82;

    // Subtle horizontal lime floor glow.
    final floorGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0),
        radius: 0.9,
        colors: [
          SnaparaV2Colors.lime.withValues(alpha: 0.34),
          SnaparaV2Colors.lime.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(size.width * 0.5, floorY),
          width: size.width * 0.9,
          height: 28,
        ),
      );
    canvas.drawRect(
      Rect.fromLTWH(0, floorY - 14, size.width, 28),
      floorGlow,
    );

    // Subtle vertical lime timeline axis at center.
    final axisPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          SnaparaV2Colors.lime.withValues(alpha: 0.55),
          SnaparaV2Colors.lime.withValues(alpha: 0.85),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(size.width * 0.5 - 1, 14, 2, size.height - 20))
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(size.width * 0.5, 16),
      Offset(size.width * 0.5, floorY + 10),
      axisPaint,
    );

    // 5 evenly spaced minimal human silhouettes.
    const count = 5;
    for (var i = 0; i < count; i++) {
      final frac = (i + 1) / (count + 1);
      final cx = size.width * frac;
      final isCenter = i == 2;
      final scale = isCenter ? 1.0 : (i == 1 || i == 3 ? 0.96 : 0.92);
      _drawSilhouette(
        canvas,
        cx: cx,
        floorY: floorY,
        figureHeight: size.height * 0.56 * scale,
        highlight: isCenter,
      );
    }
  }

  void _drawSilhouette(
    Canvas canvas, {
    required double cx,
    required double floorY,
    required double figureHeight,
    required bool highlight,
  }) {
    final topY = floorY - figureHeight;
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: highlight
            ? const [Color(0xFF4C433B), Color(0xFF282320), Color(0xFF141313)]
            : const [Color(0xFF39322C), Color(0xFF1F1C1A), Color(0xFF101011)],
      ).createShader(
        Rect.fromLTWH(cx - 18, topY, 36, figureHeight),
      );

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = highlight
          ? SnaparaV2Colors.limeSoft.withValues(alpha: 0.45)
          : const Color(0x38D4B48C);

    // Head
    final headR = figureHeight * 0.082;
    final headCenter = Offset(cx, topY + headR);
    canvas.drawCircle(headCenter, headR, bodyPaint);
    canvas.drawCircle(headCenter, headR, rimPaint);

    // Torso & legs silhouette path
    final shoulderY = topY + headR * 2.35;
    final waistY = topY + figureHeight * 0.46;
    final hipY = topY + figureHeight * 0.56;
    final shoulderW = figureHeight * 0.16;
    final waistW = figureHeight * 0.105;
    final hipW = figureHeight * 0.135;
    final legGap = figureHeight * 0.025;
    final ankleW = figureHeight * 0.032;

    final path = Path()
      ..moveTo(cx - shoulderW, shoulderY)
      ..quadraticBezierTo(cx, shoulderY - 4, cx + shoulderW, shoulderY)
      ..lineTo(cx + waistW, waistY)
      ..lineTo(cx + hipW, hipY)
      ..lineTo(cx + legGap + ankleW * 2, floorY)
      ..lineTo(cx + legGap, floorY)
      ..lineTo(cx, hipY + figureHeight * 0.04)
      ..lineTo(cx - legGap, floorY)
      ..lineTo(cx - legGap - ankleW * 2, floorY)
      ..lineTo(cx - hipW, hipY)
      ..lineTo(cx - waistW, waistY)
      ..close();

    canvas.drawPath(path, bodyPaint);
    canvas.drawPath(path, rimPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
