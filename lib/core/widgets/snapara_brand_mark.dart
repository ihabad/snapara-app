import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/snapara_tokens.dart';

/// Official Snapara logo mark rendered strictly from the bundled official asset
/// (`assets/brand/snapara-symbol-white.png`) with zero redraws or replacements.
class SnaparaBrandMark extends StatelessWidget {
  const SnaparaBrandMark({
    this.size = 56,
    this.framedOnDark = false,
    super.key,
  });

  final double size;
  final bool framedOnDark;

  static const String assetPath = 'assets/brand/snapara-symbol-white.png';

  @override
  Widget build(BuildContext context) {
    final isLight = !context.isDark;
    final useFrame = isLight || framedOnDark;
    final symbolSize = useFrame ? size * 0.68 : size;

    final mark = Image.asset(
      assetPath,
      excludeFromSemantics: true,
      width: symbolSize,
      height: symbolSize,
      fit: BoxFit.contain,
      color: AppTheme.brandAccent,
      errorBuilder: (context, error, stack) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.brandAccent,
          borderRadius: SnaparaShape.control,
        ),
        child: SizedBox.square(
          dimension: symbolSize,
          child: Icon(
            Icons.camera_enhance_outlined,
            size: size * 0.45,
            color: AppTheme.pureBlack,
          ),
        ),
      ),
    );

    if (!useFrame) return mark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isLight ? AppTheme.pureBlack : context.palette.surfaceContainer,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: isLight
            ? null
            : Border.all(color: context.hairlineColor, width: 0.75),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: mark),
      ),
    );
  }
}

enum SnaparaAuthProvider { apple, google }

/// Clean, neutral provider button for Apple and Google sign-in.
class SnaparaProviderButton extends StatelessWidget {
  const SnaparaProviderButton({
    required this.provider,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final SnaparaAuthProvider provider;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final isApple = provider == SnaparaAuthProvider.apple;
    final background = isDark
        ? context.palette.surfaceContainer
        : AppTheme.pureWhite;
    final foreground = context.palette.onSurface;

    final iconWidget = switch (provider) {
      SnaparaAuthProvider.apple => Icon(
        Icons.apple,
        size: 20,
        color: foreground,
      ),
      SnaparaAuthProvider.google => Image.asset(
        'assets/showcase/providers/google-g.png',
        width: 18,
        height: 18,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) =>
            Icon(Icons.g_mobiledata_rounded, size: 22, color: foreground),
      ),
    };

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: BorderSide(color: context.hairlineColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashFactory: NoSplash.splashFactory,
          highlightColor: foreground.withValues(alpha: 0.08),
          focusColor: foreground.withValues(alpha: 0.12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 52,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.lg,
                vertical: SnaparaSpace.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  iconWidget,
                  SizedBox(width: isApple ? 10 : 10),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.buttonLabel.copyWith(
                        fontWeight: FontWeight.w500,
                        color: onPressed == null
                            ? context.palette.onSurfaceVariant
                            : foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
