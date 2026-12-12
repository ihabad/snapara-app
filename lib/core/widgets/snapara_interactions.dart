import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';
import 'snapara_components.dart';
import 'snapara_scaffold.dart';

class SnaparaSegments<T> extends StatelessWidget {
  const SnaparaSegments({
    required this.choices,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> choices;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final vertical = context.expandedText || constraints.maxWidth < 270;
      final segments = [
        for (final entry in choices.entries)
          _Segment(
            label: entry.value,
            selected: value == entry.key,
            onSelected: () => onChanged(entry.key),
          ),
      ];
      if (vertical) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: segments,
        );
      }
      return SnaparaSurface(
        padding: const EdgeInsets.all(SnaparaSpace.xs),
        child: Row(
          children: [for (final segment in segments) Expanded(child: segment)],
        ),
      );
    },
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Material(
      color: selected
          ? context.palette.surfaceContainerHigh
          : Colors.transparent,
      borderRadius: SnaparaShape.media,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const Icon(Icons.check_rounded, size: 14),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.secondaryText.copyWith(
                      color: selected
                          ? context.palette.onSurface
                          : context.palette.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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

class SnaparaSwitchRow extends StatelessWidget {
  const SnaparaSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    activeThumbColor: context.palette.surface,
    activeTrackColor: context.palette.primary,
    title: Text(label, style: context.readingText),
    subtitle: subtitle == null
        ? null
        : Text(subtitle!, style: context.secondaryText),
    value: value,
    onChanged: onChanged,
  );
}

class SnaparaSlider extends StatelessWidget {
  const SnaparaSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.format,
    super.key,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final SemanticFormatterCallback? format;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SliderTheme(
      data: SliderTheme.of(context).copyWith(trackHeight: 2),
      child: Slider.adaptive(
        value: value,
        onChanged: onChanged,
        semanticFormatterCallback: format,
      ),
    ),
  );
}

Future<DateTime?> showSnaparaDatePicker(
  BuildContext context, {
  required String title,
  required String closeLabel,
  required List<DateTime> dates,
  required DateTime current,
  required String Function(DateTime) format,
}) => showSnaparaSheet<DateTime>(
  context,
  title: title,
  closeLabel: closeLabel,
  builder: (context) => SnaparaGroup(
    surface: false,
    rows: [
      for (final date in dates)
        Semantics(
          selected: date == current,
          child: SnaparaRow(
            icon: date == current ? Icons.check_rounded : Icons.today_rounded,
            title: format(date),
            onTap: () => Navigator.pop(context, date),
          ),
        ),
    ],
  ),
);

Future<bool> confirmSnaparaAction(
  BuildContext context, {
  required String title,
  required String confirm,
  required String cancel,
}) async =>
    await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;

class SnaparaContextMenu<T> extends StatelessWidget {
  const SnaparaContextMenu({
    required this.label,
    required this.choices,
    required this.onSelected,
    super.key,
  });

  final String label;
  final Map<T, String> choices;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: label,
    icon: const Icon(Icons.more_horiz_rounded),
    color: context.palette.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(borderRadius: SnaparaShape.control),
    onSelected: onSelected,
    itemBuilder: (context) => [
      for (final entry in choices.entries)
        PopupMenuItem<T>(
          value: entry.key,
          child: Text(entry.value, style: context.readingText),
        ),
    ],
  );
}
