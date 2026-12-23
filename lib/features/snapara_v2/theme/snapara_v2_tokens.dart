import 'package:material_ui/material_ui.dart';

/// Snapara 2.0 minimalist dark design tokens.
///
/// Surfaces: `#000000`, `#0B0F12`, `#121212`, `#171C20`
/// Typography: `#FFFFFF`
/// Lime accents: `#B6FF00`, `#BBFA65`
abstract final class SnaparaV2Colors {
  static const Color canvas = Color(0xFF000000);
  static const Color obsidian = Color(0xFF0B0F12);
  static const Color surface = Color(0xFF121212);
  static const Color surfaceElevated = Color(0xFF171C20);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB8FFFFFF);
  static const Color textMuted = Color(0x80FFFFFF);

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
  static const double maxContentWidth = 520;
}

abstract final class SnaparaV2Radius {
  static const BorderRadius control = BorderRadius.all(Radius.circular(14));
  static const BorderRadius card = BorderRadius.all(Radius.circular(20));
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
                      vertical: SnaparaV2Space.lg,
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
                      SnaparaV2Space.lg,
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
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: SnaparaV2Colors.lime,
          foregroundColor: SnaparaV2Colors.onLime,
          disabledBackgroundColor: SnaparaV2Colors.surfaceElevated,
          disabledForegroundColor: SnaparaV2Colors.textMuted,
          shape: const RoundedRectangleBorder(
            borderRadius: SnaparaV2Radius.control,
          ),
          textStyle: const TextStyle(
            fontSize: 16,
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

/// Secondary obsidian button with hairline border.
class SnaparaV2SecondaryButton extends StatelessWidget {
  const SnaparaV2SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: SnaparaV2Colors.surfaceElevated,
          foregroundColor: SnaparaV2Colors.textPrimary,
          side: const BorderSide(color: SnaparaV2Colors.hairline),
          shape: const RoundedRectangleBorder(
            borderRadius: SnaparaV2Radius.control,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: SnaparaV2Colors.limeSoft),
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

/// Pill badge used for isolated Demo Archive labeling and privacy tags.
class SnaparaV2Badge extends StatelessWidget {
  const SnaparaV2Badge({
    required this.label,
    this.accent = false,
    super.key,
  });

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent
            ? SnaparaV2Colors.lime.withValues(alpha: 0.14)
            : SnaparaV2Colors.surfaceElevated,
        borderRadius: SnaparaV2Radius.pill,
        border: Border.all(
          color: accent
              ? SnaparaV2Colors.limeSoft.withValues(alpha: 0.5)
              : SnaparaV2Colors.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.md,
          vertical: SnaparaV2Space.xs + 2,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: accent
                ? SnaparaV2Colors.limeSoft
                : SnaparaV2Colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
