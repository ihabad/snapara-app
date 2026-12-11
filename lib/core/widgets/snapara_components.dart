import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';

class SnaparaHeading extends StatelessWidget {
  const SnaparaHeading(
    this.label, {
    super.key,
    this.page = false,
    this.textAlign,
  });

  final String label;
  final bool page;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label,
      textAlign: textAlign,
      style: page ? context.pageTitle : context.sectionTitle,
    ),
  );
}

class SnaparaSurface extends StatelessWidget {
  const SnaparaSurface({
    required this.child,
    this.padding = const EdgeInsets.all(SnaparaSpace.lg),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.surfaceContainer,
    borderRadius: SnaparaShape.surface,
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

enum SnaparaActionStyle { primary, secondary, plain }

class SnaparaAction extends StatelessWidget {
  const SnaparaAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.kind = SnaparaActionStyle.primary,
    this.outlined = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final SnaparaActionStyle kind;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final background = switch (kind) {
      SnaparaActionStyle.primary => context.palette.primary,
      SnaparaActionStyle.secondary => context.palette.surfaceContainer,
      SnaparaActionStyle.plain => Colors.transparent,
    };
    final foreground = kind == SnaparaActionStyle.primary
        ? context.palette.onPrimary
        : context.palette.onSurface;
    return Semantics(
      button: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: outlined
              ? BorderSide(
                  color: context.palette.outlineVariant.withValues(alpha: 0.75),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashFactory: NoSplash.splashFactory,
          highlightColor: foreground.withValues(alpha: .12),
          focusColor: foreground.withValues(alpha: .18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.lg,
                vertical: SnaparaSpace.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leading case final customLeading?) ...[
                    customLeading,
                    const SizedBox(width: SnaparaSpace.sm),
                  ] else if (icon case final data?) ...[
                    Icon(
                      data,
                      size: 19,
                      color: foreground,
                      applyTextScaling: false,
                    ),
                    const SizedBox(width: SnaparaSpace.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.readingText.copyWith(
                        color: onPressed == null
                            ? context.palette.onSurfaceVariant
                            : foreground,
                        fontWeight: FontWeight.w500,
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

class SnaparaIconButton extends StatelessWidget {
  const SnaparaIconButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool? selected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    icon: Icon(icon, size: 21),
    isSelected: selected,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      visualDensity: VisualDensity.standard,
      minimumSize: const Size.square(SnaparaSpace.minTarget),
      foregroundColor: context.palette.onSurface,
      backgroundColor: selected == true
          ? context.palette.surfaceContainerHigh
          : null,
      shape: const RoundedRectangleBorder(borderRadius: SnaparaShape.control),
      splashFactory: NoSplash.splashFactory,
    ),
  );
}

class SnaparaRow extends StatelessWidget {
  const SnaparaRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.inset = SnaparaSpace.lg,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final double inset;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    splashFactory: NoSplash.splashFactory,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: inset,
          vertical: SnaparaSpace.md,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Icon(
                  icon,
                  color: context.palette.onSurfaceVariant,
                  size: 19,
                ),
              ),
            ),
            const SizedBox(width: SnaparaSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.readingText),
                  if (subtitle case final text?) ...[
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(text, style: context.secondaryText),
                  ],
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: SnaparaSpace.sm),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: context.palette.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class SnaparaGroup extends StatelessWidget {
  const SnaparaGroup({
    required this.rows,
    this.inset = 48,
    this.surface = true,
    super.key,
  });

  final List<Widget> rows;
  final double inset;
  final bool surface;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index != 0) SnaparaDivider(indent: inset),
          row,
        ],
      ],
    );
    return surface
        ? SnaparaSurface(padding: EdgeInsets.zero, child: content)
        : content;
  }
}

class SnaparaDivider extends StatelessWidget {
  const SnaparaDivider({this.indent = 0, super.key});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: indent),
    child: Divider(
      height: 1,
      thickness: .5,
      color: context.palette.outlineVariant,
    ),
  );
}

class SnaparaStatus extends StatelessWidget {
  const SnaparaStatus(this.label, {required this.icon, super.key});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(top: 2),
        child: Icon(icon, size: 17, color: context.palette.onSurfaceVariant),
      ),
      const SizedBox(width: SnaparaSpace.sm),
      Flexible(child: Text(label, style: context.secondaryText)),
    ],
  );
}
