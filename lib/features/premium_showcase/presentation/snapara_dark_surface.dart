import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';

/// Minimalist Apple-inspired dark surface tokens and lime-green accents.
abstract final class SnaparaDarkPalette {
  static const canvas = Color(0xFF000000);
  static const surfaceDeep = Color(0xFF0B0F12);
  static const surfaceElevated = Color(0xFF121212);
  static const surfaceCard = Color(0xFF171C20);

  static const limePrimary = Color(0xFFB6FF00);
  static const limeSoft = Color(0xFFBBFA65);

  static const inkPrimary = Color(0xFFF5F7F8);
  static const inkSecondary = Color(0xFF9AA3AB);
  static const inkMuted = Color(0xFF6B747C);

  static const hairline = Color(0x1FFFFFFF);
  static const glassFill = Color(0xB3171C20);
}

/// Subtle glassmorphic container without excessive glow or visual clutter.
class SnaparaGlassPanel extends StatelessWidget {
  const SnaparaGlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(SnaparaSpace.lg),
    this.borderRadius = SnaparaShape.card,
    this.accentBorder = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final bool accentBorder;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderColor = accentBorder
        ? SnaparaDarkPalette.limePrimary.withValues(alpha: 0.32)
        : SnaparaDarkPalette.hairline;

    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: SnaparaDarkPalette.glassFill,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );

    if (reduceMotion) {
      return panel;
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: panel,
      ),
    );
  }
}

/// Non-intrusive compliance notice distinguishing AI simulations and nutritional
/// estimates from medical advice or guaranteed outcomes.
class SnaparaComplianceNotice extends StatelessWidget {
  const SnaparaComplianceNotice({
    required this.message,
    this.operatorNote = 'Operated by Flashframe Management LLC.',
    super.key,
  });

  final String message;
  final String operatorNote;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$message $operatorNote',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaSpace.md,
          vertical: SnaparaSpace.md,
        ),
        decoration: BoxDecoration(
          color: SnaparaDarkPalette.surfaceDeep,
          borderRadius: SnaparaShape.surface,
          border: Border.all(color: SnaparaDarkPalette.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: SnaparaDarkPalette.inkSecondary,
              ),
            ),
            const SizedBox(width: SnaparaSpace.sm),
            Expanded(
              child: Text(
                '$message $operatorNote',
                style: const TextStyle(
                  color: SnaparaDarkPalette.inkSecondary,
                  fontSize: 12,
                  height: 1.45,
                  letterSpacing: -0.05,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
