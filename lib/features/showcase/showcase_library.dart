import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_fields.dart';
import '../../core/widgets/snapara_interactions.dart';
import '../../core/widgets/snapara_media.dart';
import '../../core/widgets/snapara_scaffold.dart';
import 'showcase_widgets.dart';

enum _PhotoPeriod { all, current, previous }

class LibraryPreview extends StatefulWidget {
  const LibraryPreview({
    required this.onBack,
    this.initiallyEmpty = false,
    this.initiallySparse = false,
    super.key,
  });

  final VoidCallback onBack;
  final bool initiallyEmpty;
  final bool initiallySparse;

  @override
  State<LibraryPreview> createState() => _LibraryPreviewState();
}

class _LibraryPreviewState extends State<LibraryPreview> {
  final _search = TextEditingController();
  final _selected = <PreviewPhotoAsset>{};
  bool _selecting = false;
  _PhotoPeriod _period = _PhotoPeriod.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _showPhoto(BuildContext context, PreviewPhotoAsset photo) {
    final strings = context.strings;
    final date = context.fullDate(photo.date);
    return showSnaparaSheet<void>(
      context,
      title: date,
      closeLabel: strings.showcaseClose,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SnaparaContextMenu<int>(
              label: strings.showcasePhotoDetail,
              choices: {0: strings.showcaseOriginalFile},
              onSelected: (_) => context.showSampleFeedback(),
            ),
          ),
          SnaparaPhotoViewer(
            image: PreviewPhoto(photo: photo, fit: BoxFit.contain),
            caption: strings.showcaseOriginalFile,
          ),
        ],
      ),
    );
  }

  Future<void> _changeSelection(BuildContext context) async {
    if (!_selecting || _selected.isEmpty) {
      setState(() => _selecting = !_selecting);
      return;
    }
    final strings = context.strings;
    final clear = await confirmSnaparaAction(
      context,
      title: strings.showcaseDiscardSelection,
      confirm: strings.showcaseClear,
      cancel: strings.showcaseKeepEditing,
    );
    if (clear && mounted) {
      setState(() {
        _selected.clear();
        _selecting = false;
      });
    }
  }

  Future<void> _showFilters(BuildContext context) async {
    final strings = context.strings;
    final period = await showSnaparaSheet<_PhotoPeriod>(
      context,
      title: strings.showcaseFilters,
      closeLabel: strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        surface: false,
        rows: [
          for (final (value, title) in [
            (_PhotoPeriod.all, strings.showcaseAllPhotos),
            (_PhotoPeriod.current, strings.showcaseThisMonth),
            (_PhotoPeriod.previous, strings.showcasePreviousMonth),
          ])
            Semantics(
              selected: value == _period,
              child: SnaparaRow(
                icon: value == _period
                    ? Icons.check_rounded
                    : Icons.calendar_month_outlined,
                title: title,
                onTap: () => Navigator.pop(context, value),
              ),
            ),
        ],
      ),
    );
    if (period != null && mounted) setState(() => _period = period);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final photos = <PreviewPhotoAsset>[
      if (!widget.initiallyEmpty) PreviewPhotoAsset.recent,
      if (!widget.initiallyEmpty && !widget.initiallySparse)
        PreviewPhotoAsset.first,
    ];
    final query = _search.text.trim().toLowerCase();
    final matching = photos.where((photo) {
      final periodMatches = switch (_period) {
        _PhotoPeriod.all => true,
        _PhotoPeriod.current => photo == PreviewPhotoAsset.recent,
        _PhotoPeriod.previous => photo == PreviewPhotoAsset.first,
      };
      final attributes =
          '${context.fullDate(photo.date)} ${context.photoDate(photo.date)} ${strings.showcaseFront}';
      return periodMatches && attributes.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaTopBar(
          leading: BackButton(onPressed: widget.onBack),
          trailing: SnaparaAction(
            label: _selecting ? strings.showcaseDone : strings.showcaseSelect,
            kind: SnaparaActionStyle.plain,
            onPressed: photos.isEmpty ? null : () => _changeSelection(context),
          ),
        ),
        PreviewTitle(strings.showcaseLibrary),
        const SizedBox(height: SnaparaSpace.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SnaparaField(
                label: strings.showcaseSearchPhotos,
                action: TextInputAction.search,
                controller: _search,
                search: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: SnaparaSpace.sm),
            SnaparaIconButton(
              label: strings.showcaseFilters,
              icon: Icons.tune_rounded,
              selected: _period != _PhotoPeriod.all,
              onPressed: () => _showFilters(context),
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.xl),
        if (matching.isEmpty)
          SnaparaState(
            kind: SnaparaStateKind.empty,
            title: photos.isEmpty
                ? strings.showcaseNoPhotos
                : strings.showcaseNoResults,
            message: photos.isEmpty ? strings.showcaseEmptyPhotoMessage : null,
            action: photos.isEmpty
                ? null
                : SnaparaAction(
                    label: strings.showcaseClear,
                    kind: SnaparaActionStyle.secondary,
                    onPressed: () => setState(() {
                      _search.clear();
                      _period = _PhotoPeriod.all;
                    }),
                  ),
          )
        else ...[
          SnaparaPhotoGrid(
            tiles: [
              for (final photo in matching)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SnaparaHeading(
                      DateFormat.yMMMM(context.previewLocale)
                          .format(photo.date),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    _ArchiveTile(
                      photo: photo,
                      selected: _selected.contains(photo),
                      selecting: _selecting,
                      onTap: () {
                        if (_selecting) {
                          setState(() {
                            if (!_selected.remove(photo)) _selected.add(photo);
                          });
                        } else {
                          _showPhoto(context, photo);
                        }
                      },
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(strings.showcaseThumbnailNotice, style: context.secondaryText),
        ],
      ],
    );
  }
}

class _ArchiveTile extends StatelessWidget {
  const _ArchiveTile({
    required this.photo,
    required this.selected,
    required this.selecting,
    required this.onTap,
  });

  final PreviewPhotoAsset photo;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = context.photoDate(photo.date);
    return Semantics(
      label: '${context.strings.showcaseSamplePhoto}, $date',
      selected: selecting ? selected : null,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: SnaparaShape.media,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PreviewPhoto(
                        photo: photo,
                        alignment: Alignment.topCenter,
                        decorative: true,
                      ),
                      if (selecting)
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.palette.surface,
                            ),
                            child: Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: selected
                                  ? context.palette.primary
                                  : context.palette.onSurface,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.sm),
              Text(date, style: context.metadata),
            ],
          ),
        ),
      ),
    );
  }
}
