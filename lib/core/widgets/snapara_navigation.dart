import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/snapara_tokens.dart';
import 'snapara_components.dart';
import 'snapara_scaffold.dart';

class SnaparaDestination {
  const SnaparaDestination(this.label, this.icon, this.onPressed);

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

class SnaparaNavigation extends StatelessWidget {
  const SnaparaNavigation({
    required this.destinations,
    required this.selectedIndex,
    this.prominentIndex,
    this.menuLabel = '',
    this.closeLabel = '',
    super.key,
  });

  final List<SnaparaDestination> destinations;
  final int selectedIndex;
  final int? prominentIndex;
  final String menuLabel;
  final String closeLabel;

  void _showDestinations(BuildContext context) async {
    final index = await showSnaparaSheet<int>(
      context,
      title: menuLabel,
      closeLabel: closeLabel,
      builder: (sheetContext) => SnaparaGroup(
        surface: false,
        rows: [
          for (final (index, destination) in destinations.indexed)
            Semantics(
              selected: index == selectedIndex,
              child: SnaparaRow(
                icon: index == selectedIndex
                    ? Icons.check_rounded
                    : destination.icon,
                title: destination.label,
                onTap: () => Navigator.pop(sheetContext, index),
              ),
            ),
        ],
      ),
    );
    if (index != null && context.mounted) destinations[index].onPressed();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.palette.surface,
    child: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              (context.expandedText || constraints.maxWidth < 300) &&
              menuLabel.isNotEmpty;
          if (compact) {
            final current = selectedIndex >= 0
                ? destinations[selectedIndex].label
                : menuLabel;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      hint: current == menuLabel ? null : menuLabel,
                      child: SnaparaAction(
                        label: current,
                        icon: Icons.menu_rounded,
                        kind: SnaparaActionStyle.plain,
                        onPressed: () => _showDestinations(context),
                      ),
                    ),
                  ),
                  if (prominentIndex case final index?)
                    _CompactCenterCameraButton(
                      destination: destinations[index],
                      selected: selectedIndex == index,
                    ),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              SnaparaSpace.md,
              SnaparaSpace.xs,
              SnaparaSpace.md,
              SnaparaSpace.sm,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
                boxShadow: context.subtleCardShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.xs,
                  vertical: 4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (index, entry) in destinations.indexed)
                      Expanded(
                        flex: index == prominentIndex ? 12 : 10,
                        child: _DestinationButton(
                          destination: entry,
                          selected: index == selectedIndex,
                          prominent: index == prominentIndex,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _CompactCenterCameraButton extends StatelessWidget {
  const _CompactCenterCameraButton({
    required this.destination,
    required this.selected,
  });

  final SnaparaDestination destination;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    label: destination.label,
    selected: selected,
    button: true,
    onTap: destination.onPressed,
    excludeSemantics: true,
    child: Material(
      color: AppTheme.brandAccent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: destination.onPressed,
        splashFactory: NoSplash.splashFactory,
        child: const SizedBox.square(
          dimension: SnaparaSpace.minTarget,
          child: Center(
            child: Icon(
              Icons.camera_alt_rounded,
              size: 24,
              color: AppTheme.pureBlack,
            ),
          ),
        ),
      ),
    ),
  );
}

class _DestinationButton extends StatelessWidget {
  const _DestinationButton({
    required this.destination,
    required this.selected,
    required this.prominent,
  });

  final SnaparaDestination destination;
  final bool selected;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    if (prominent) {
      return Semantics(
        label: destination.label,
        selected: selected,
        button: true,
        onTap: destination.onPressed,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: destination.onPressed,
            borderRadius: SnaparaShape.surface,
            splashFactory: NoSplash.splashFactory,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.brandAccent,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: context.palette.onSurface,
                                width: 2,
                              )
                            : null,
                      ),
                      child: Icon(
                        destination.icon,
                        size: 22,
                        color: AppTheme.pureBlack,
                        applyTextScaling: false,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      destination.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: context.metadata.copyWith(
                        color: selected
                            ? context.accentInk
                            : context.palette.onSurface,
                        fontSize: 11,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 2,
                      width: 12,
                      child: selected
                          ? ColoredBox(color: context.accentInk)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final color = selected
        ? context.accentInk
        : context.palette.onSurfaceVariant;
    return Semantics(
      label: destination.label,
      selected: selected,
      button: true,
      onTap: destination.onPressed,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: destination.onPressed,
          borderRadius: SnaparaShape.control,
          splashFactory: NoSplash.splashFactory,
          focusColor: context.palette.surfaceContainerHigh,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 24,
                    child: Center(
                      child: Icon(
                        destination.icon,
                        size: 21,
                        color: color,
                        applyTextScaling: false,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.metadata.copyWith(
                      color: color,
                      fontSize: 11,
                      height: 1.15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 2,
                    width: 12,
                    child: selected
                        ? ColoredBox(color: context.accentInk)
                        : null,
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
