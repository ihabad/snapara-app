import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Screen 02 — Welcome Screen.
/// Official logo, tagline, refined Light/Dark-adaptive editorial transformation
/// preview card, top-right globe icon (opens Language only on tap), and
/// Create Account / Log In CTAs.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return SnaparaScaffold(
      header: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          SnaparaSpace.gutter,
          SnaparaSpace.xs,
          SnaparaSpace.sm,
          0,
        ),
        child: SnaparaTopBar(
          trailing: SnaparaIconButton(
            label: s.languageChooseTitle,
            icon: Icons.language_rounded,
            onPressed: () => context.push('/language'),
          ),
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaSpace.sm),
          Center(
            child: Column(
              children: [
                const SnaparaBrandMark(size: 64),
                const SizedBox(height: SnaparaSpace.lg),
                Text(
                  s.showcaseBrand,
                  textAlign: TextAlign.center,
                  style: context.displayTitle.copyWith(fontSize: 32),
                ),
                const SizedBox(height: SnaparaSpace.xs + 2),
                Text(
                  s.showcaseWelcomeTitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          _EditorialTransformationCard(
            dayOneLabel: s.welcomePreviewDayOne,
            dayNinetyLabel: s.welcomePreviewDayNinety,
            caption: s.welcomePreviewCaption,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.welcomeCreateAccount,
            onPressed: () => context.push('/register'),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.welcomeLogIn,
            kind: SnaparaActionStyle.secondary,
            outlined: true,
            onPressed: () => context.push('/sign-in'),
          ),
          const SizedBox(height: SnaparaSpace.lg),
        ],
      ),
    );
  }
}

/// Clean, understated side-by-side comparison preview card that follows the
/// active Light or Dark surface palette naturally (zero forced black blocks,
/// neon glow rings, or external showcase asset dependencies).
class _EditorialTransformationCard extends StatelessWidget {
  const _EditorialTransformationCard({
    required this.dayOneLabel,
    required this.dayNinetyLabel,
    required this.caption,
  });

  final String dayOneLabel;
  final String dayNinetyLabel;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;
    final leftPaneBg = palette.surfaceContainerLow;
    final rightPaneBg = isDark
        ? palette.surfaceContainer
        : palette.surfaceContainerLowest;
    final leftSilhouetteFill = palette.onSurface.withValues(
      alpha: isDark ? 0.14 : 0.10,
    );
    final leftSilhouetteStroke = palette.onSurface.withValues(
      alpha: isDark ? 0.24 : 0.18,
    );
    final rightSilhouetteFill = palette.onSurface.withValues(
      alpha: isDark ? 0.24 : 0.16,
    );
    final rightSilhouetteStroke = palette.onSurface.withValues(
      alpha: isDark ? 0.42 : 0.30,
    );
    final frameTickColor = palette.onSurface.withValues(
      alpha: isDark ? 0.18 : 0.14,
    );

    return Semantics(
      image: true,
      label: '$dayOneLabel — $dayNinetyLabel. $caption',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceContainerLow,
          borderRadius: SnaparaShape.card,
          border: Border.all(color: context.hairlineColor),
          boxShadow: context.subtleCardShadow,
        ),
        child: ClipRRect(
          borderRadius: SnaparaShape.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ComparisonPane(
                            background: leftPaneBg,
                            pillLabel: dayOneLabel,
                            highlighted: false,
                            silhouetteFill: leftSilhouetteFill,
                            silhouetteStroke: leftSilhouetteStroke,
                            frameTickColor: frameTickColor,
                            shoulderScale: 0.25,
                            waistScale: 0.19,
                          ),
                        ),
                        Expanded(
                          child: _ComparisonPane(
                            background: rightPaneBg,
                            pillLabel: dayNinetyLabel,
                            highlighted: true,
                            silhouetteFill: rightSilhouetteFill,
                            silhouetteStroke: rightSilhouetteStroke,
                            frameTickColor: frameTickColor,
                            shoulderScale: 0.28,
                            waistScale: 0.16,
                          ),
                        ),
                      ],
                    ),
                    // Subtle vertical center divider and neutral compare badge.
                    IgnorePointer(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 1,
                            height: double.infinity,
                            child: ColoredBox(color: context.hairlineColor),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: palette.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: context.hairlineColor),
                            ),
                            child: Icon(
                              Icons.compare_arrows_rounded,
                              size: 15,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  border: Border(
                    top: BorderSide(color: context.hairlineColor, width: 1),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.lg,
                    vertical: SnaparaSpace.md - 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: SnaparaSpace.xs + 2),
                      Flexible(
                        child: Text(
                          caption,
                          textAlign: TextAlign.center,
                          style: context.metadata.copyWith(
                            color: palette.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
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

class _ComparisonPane extends StatelessWidget {
  const _ComparisonPane({
    required this.background,
    required this.pillLabel,
    required this.highlighted,
    required this.silhouetteFill,
    required this.silhouetteStroke,
    required this.frameTickColor,
    required this.shoulderScale,
    required this.waistScale,
  });

  final Color background;
  final String pillLabel;
  final bool highlighted;
  final Color silhouetteFill;
  final Color silhouetteStroke;
  final Color frameTickColor;
  final double shoulderScale;
  final double waistScale;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: background,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: _MinimalSilhouettePainter(
            fill: silhouetteFill,
            stroke: silhouetteStroke,
            frameTickColor: frameTickColor,
            shoulderScale: shoulderScale,
            waistScale: waistScale,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.sm + 2),
            child: _MilestonePill(
              label: pillLabel,
              highlighted: highlighted,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MilestonePill extends StatelessWidget {
  const _MilestonePill({required this.label, required this.highlighted});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final background = highlighted ? AppTheme.brandAccent : palette.surface;
    final foreground = highlighted
        ? AppTheme.pureBlack
        : palette.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: SnaparaShape.pill,
        border: highlighted ? null : Border.all(color: context.hairlineColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.metadata.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MinimalSilhouettePainter extends CustomPainter {
  const _MinimalSilhouettePainter({
    required this.fill,
    required this.stroke,
    required this.frameTickColor,
    required this.shoulderScale,
    required this.waistScale,
  });

  final Color fill;
  final Color stroke;
  final Color frameTickColor;
  final double shoulderScale;
  final double waistScale;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle corner frame guides inside each pane.
    final tickPaint = Paint()
      ..color = frameTickColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const inset = 14.0;
    const arm = 9.0;
    // Bottom-left corner guide.
    canvas.drawPath(
      Path()
        ..moveTo(inset, size.height - inset - arm)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + arm, size.height - inset),
      tickPaint,
    );
    // Bottom-right corner guide.
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset - arm),
      tickPaint,
    );

    // Clean, minimal centered silhouette.
    final centerX = size.width / 2;
    final headR = math.min(size.height * 0.085, size.width * 0.11);
    final headY = size.height * 0.36;
    final neckBottomY = headY + headR + size.height * 0.04;
    final shoulderW = size.width * shoulderScale;
    final waistW = size.width * waistScale;
    final bottomY = size.height * 0.88;

    final fillPaint = Paint()..color = fill;
    final strokePaint = Paint()
      ..color = stroke
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(Offset(centerX, headY), headR, fillPaint);
    canvas.drawCircle(Offset(centerX, headY), headR, strokePaint);

    final body = Path()
      ..moveTo(centerX - shoulderW * 0.36, neckBottomY)
      ..quadraticBezierTo(
        centerX - shoulderW,
        neckBottomY + 4,
        centerX - shoulderW * 0.94,
        neckBottomY + size.height * 0.14,
      )
      ..quadraticBezierTo(
        centerX - waistW * 1.10,
        size.height * 0.70,
        centerX - waistW,
        bottomY,
      )
      ..lineTo(centerX + waistW, bottomY)
      ..quadraticBezierTo(
        centerX + waistW * 1.10,
        size.height * 0.70,
        centerX + shoulderW * 0.94,
        neckBottomY + size.height * 0.14,
      )
      ..quadraticBezierTo(
        centerX + shoulderW,
        neckBottomY + 4,
        centerX + shoulderW * 0.36,
        neckBottomY,
      )
      ..close();

    canvas.drawPath(body, fillPaint);
    canvas.drawPath(body, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _MinimalSilhouettePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.stroke != stroke ||
      oldDelegate.frameTickColor != frameTickColor ||
      oldDelegate.shoulderScale != shoulderScale ||
      oldDelegate.waistScale != waistScale;
}
