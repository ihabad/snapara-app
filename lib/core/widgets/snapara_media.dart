import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';
import 'snapara_components.dart';

enum SnaparaStateKind { loading, empty, error }

class SnaparaState extends StatelessWidget {
  const SnaparaState({
    required this.kind,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    super.key,
  });

  final SnaparaStateKind kind;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: kind != SnaparaStateKind.empty,
    child: compact
        ? Center(
            child: Semantics(
              label: title,
              child: ExcludeSemantics(child: _StateIcon(kind)),
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: SnaparaSpace.xxl),
            child: Column(
              children: [
                _StateIcon(kind),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaHeading(title),
                if (message case final text?) ...[
                  const SizedBox(height: SnaparaSpace.sm),
                  Text(
                    text,
                    style: context.secondaryText,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (action case final item?) ...[
                  const SizedBox(height: SnaparaSpace.lg),
                  item,
                ],
              ],
            ),
          ),
  );
}

class _StateIcon extends StatelessWidget {
  const _StateIcon(this.kind);

  final SnaparaStateKind kind;

  @override
  Widget build(BuildContext context) => switch (kind) {
    SnaparaStateKind.loading => CupertinoActivityIndicator(
      color: context.palette.onSurfaceVariant,
    ),
    SnaparaStateKind.empty => Icon(
      Icons.photo_library_outlined,
      size: 28,
      color: context.palette.onSurfaceVariant,
    ),
    SnaparaStateKind.error => Icon(
      Icons.broken_image_outlined,
      size: 25,
      color: context.palette.onSurfaceVariant,
    ),
  };
}

class SnaparaPhotoGrid extends StatelessWidget {
  const SnaparaPhotoGrid({required this.tiles, super.key});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = context.expandedText || constraints.maxWidth < 280
          ? 1
          : 2;
      final width =
          (constraints.maxWidth - (columns - 1) * SnaparaSpace.md) / columns;
      return Wrap(
        spacing: SnaparaSpace.md,
        runSpacing: SnaparaSpace.lg,
        children: [
          for (final tile in tiles) SizedBox(width: width, child: tile),
        ],
      );
    },
  );
}

class SnaparaPhotoViewer extends StatelessWidget {
  const SnaparaPhotoViewer({
    required this.image,
    required this.caption,
    super.key,
  });

  final Widget image;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AspectRatio(
        aspectRatio: .75,
        child: InteractiveViewer(
          maxScale: 3,
          child: ClipRRect(borderRadius: SnaparaShape.media, child: image),
        ),
      ),
      const SizedBox(height: SnaparaSpace.md),
      Text(caption, textAlign: TextAlign.center, style: context.metadata),
    ],
  );
}

class SnaparaChart extends StatelessWidget {
  const SnaparaChart({required this.label, required this.points, super.key});

  final String label;
  final List<({double fraction, String day, String value})> points;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SnaparaHeading(label),
      const SizedBox(height: SnaparaSpace.md),
      if (context.expandedText)
        for (final point in points)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '${point.day} · ${point.value}',
              style: context.metadata,
            ),
          )
      else
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in points)
              Expanded(
                child: Semantics(
                  label: '${point.day}, ${point.value}',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: 20,
                            height: (point.fraction * 64)
                                .clamp(0, 64)
                                .toDouble(),
                            decoration: BoxDecoration(
                              color: context.palette.onSurfaceVariant
                                  .withValues(alpha: .68),
                              borderRadius: SnaparaShape.media,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          point.day,
                          style: context.metadata,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}
