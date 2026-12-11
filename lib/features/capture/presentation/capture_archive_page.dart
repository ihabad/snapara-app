part of 'capture_lab.dart';

class _ArchivePage extends StatefulWidget {
  const _ArchivePage({required this.library});

  final CaptureLibrary library;

  @override
  State<_ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<_ArchivePage>
    with WidgetsBindingObserver {
  static const _pageSize = 16;
  final _search = TextEditingController();
  final _photos = <CapturedPhoto>[];
  final _selected = <String>{};
  int _generation = 0;
  bool _paused = false;
  bool _loading = false;
  bool _failed = false;
  bool _more = true;
  bool _selecting = false;
  CapturePose? _pose;
  Timer? _searchDelay;

  String get _query => _search.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load(reset: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) &&
        !_paused) {
      _searchDelay?.cancel();
      setState(() {
        ++_generation;
        _paused = true;
        _loading = _selecting = false;
        _photos.clear();
        _selected.clear();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDelay?.cancel();
    _search.dispose();
    super.dispose();
  }

  bool _matches(
    CapturedPhoto photo,
    MaterialLocalizations formats,
    Map<CapturePose, String> labels,
  ) {
    if (_pose != null && photo.pose != _pose) return false;
    if (_query.isEmpty) return true;
    final date = photo.takenAt.toLocal();
    return '${formats.formatFullDate(date)} ${formats.formatMediumDate(date)} '
            '${date.toIso8601String().split('T').first} ${labels[photo.pose]}'
        .toLowerCase()
        .contains(_query);
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loading || !_more || _paused)) return;
    final generation = ++_generation;
    setState(() {
      if (reset) {
        _photos.clear();
        _selected.clear();
        _more = true;
      }
      _loading = true;
      _paused = _failed = false;
    });
    try {
      final page = await widget.library.list(null, offset: _photos.length);
      if (!mounted || generation != _generation) return;
      setState(() {
        _photos.addAll(page);
        _more = page.length == _pageSize;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _searchChanged([String? _]) {
    setState(() {});
    _searchDelay?.cancel();
    if (_query.isEmpty && _pose == null) return;
    _searchDelay = Timer(const Duration(milliseconds: 250), _findFirstMatch);
  }

  Future<void> _findFirstMatch() async {
    final query = _query;
    final pose = _pose;
    final formats = MaterialLocalizations.of(context);
    final labels = context.poseLabels;
    // Search later metadata pages without decrypting their images.
    for (var page = 0; page < 8 && mounted; page++) {
      if (!_more ||
          _loading ||
          _failed ||
          _paused ||
          _query != query ||
          _pose != pose ||
          _photos.any((photo) => _matches(photo, formats, labels))) {
        return;
      }
      await _load();
    }
  }

  Future<void> _addPhotos() async {
    await context.push<void>(CaptureLabScene.intake.path);
    if (mounted && !_paused) await _load(reset: true);
  }

  Future<void> _filter() async {
    final s = context.words;
    // Wrap the nullable value so a dismissed sheet does not clear the filter.
    final choice = await showSnaparaSheet<(CapturePose?,)>(
      context,
      title: s.showcaseFilters,
      closeLabel: s.showcaseClose,
      builder: (context) => SnaparaGroup(
        surface: false,
        rows: [
          for (final entry in <CapturePose?, String>{
            null: s.showcaseAllPhotos,
            ...context.poseLabels,
          }.entries)
            Semantics(
              selected: entry.key == _pose,
              child: SnaparaRow(
                icon: entry.key == _pose
                    ? Icons.check_rounded
                    : Icons.photo_outlined,
                title: entry.value,
                onTap: () => Navigator.pop(context, (entry.key,)),
              ),
            ),
        ],
      ),
    );
    if (mounted && choice != null) {
      _pose = choice.$1;
      _searchChanged();
    }
  }

  void _toggleSelection() => setState(() {
    _selecting = !_selecting;
    if (!_selecting) _selected.clear();
  });

  void _open(CapturedPhoto photo) {
    if (_selecting) {
      setState(() {
        if (!_selected.remove(photo.id)) _selected.add(photo.id);
      });
      return;
    }
    final s = context.words;
    final date = MaterialLocalizations.of(context)
        .formatFullDate(photo.takenAt.toLocal());
    unawaited(
      showSnaparaSheet<void>(
        context,
        title: date,
        closeLabel: s.showcaseClose,
        builder: (context) => SnaparaPhotoViewer(
          image: _VaultImage(
            id: photo.id,
            library: widget.library,
            original: true,
          ),
          caption:
              '${s.showcaseOriginalFile} · ${context.poseLabels[photo.pose]}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final dates = MaterialLocalizations.of(context);
    final labels = context.poseLabels;
    final groups = <DateTime, List<CapturedPhoto>>{};
    for (final photo in _photos.where(
      (photo) => _matches(photo, dates, labels),
    )) {
      final day = DateUtils.dateOnly(photo.takenAt.toLocal());
      (groups[day] ??= []).add(photo);
    }

    return _CapturePage(
      title: null,
      onBack: context.backToLab,
      trailing: _photos.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SnaparaIconButton(
                  label: s.labLibraryAdd,
                  icon: Icons.add_rounded,
                  onPressed: _addPhotos,
                ),
                SnaparaAction(
                  label: _selecting ? s.showcaseDone : s.showcaseSelect,
                  kind: SnaparaActionStyle.plain,
                  onPressed: _toggleSelection,
                ),
              ],
            ),
      body: LayoutBuilder(
        builder: (context, limits) {
          final wide = math.min(
            limits.maxWidth - 40,
            SnaparaSpace.pageMaxWidth,
          );
          final gutters = (limits.maxWidth - wide) / 2;
          final columns = context.expandedText || wide < 290
              ? 1
              : wide >= 580
              ? 3
              : 2;
          final tileWidth = (wide - (columns - 1) * SnaparaSpace.md) / columns;
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutters, 8, gutters, 16),
                sliver: SliverToBoxAdapter(child: _top(context)),
              ),
              if (_photos.isEmpty || groups.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: gutters),
                  sliver: SliverToBoxAdapter(child: _empty(context)),
                ),
              for (final entry in groups.entries) ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutters, 12, gutters, 8),
                  sliver: SliverToBoxAdapter(
                    child: SnaparaHeading(dates.formatFullDate(entry.key)),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutters, 0, gutters, 16),
                  sliver: columns == 1
                      ? SliverList.separated(
                          itemCount: entry.value.length,
                          itemBuilder: (context, index) =>
                              _tile(entry.value[index]),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: SnaparaSpace.md),
                        )
                      : SliverGrid.builder(
                          itemCount: entry.value.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: SnaparaSpace.md,
                                mainAxisSpacing: SnaparaSpace.sm,
                                mainAxisExtent:
                                    tileWidth / .83 +
                                    MediaQuery.textScalerOf(context).scale(72),
                              ),
                          itemBuilder: (context, index) =>
                              _tile(entry.value[index]),
                        ),
                ),
              ],
              if (_photos.isNotEmpty && (_failed || _more))
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutters, 0, gutters, 24),
                  sliver: SliverToBoxAdapter(
                    child: SnaparaAction(
                      label: _failed
                          ? s.labRetry
                          : _loading
                          ? s.labLibraryLoading
                          : s.labMore,
                      kind: SnaparaActionStyle.secondary,
                      onPressed: _loading ? null : _load,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _top(BuildContext context) {
    final s = context.words;
    final expanded = context.expandedText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaHeading(s.showcaseLibrary, page: true),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: SnaparaSpace.md),
          if (expanded) ...[
            Text(s.showcaseSearchPhotos, style: context.secondaryText),
            const SizedBox(height: SnaparaSpace.sm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SnaparaField(
                  label: expanded
                      ? MaterialLocalizations.of(context).searchFieldLabel
                      : s.showcaseSearchPhotos,
                  controller: _search,
                  search: true,
                  action: TextInputAction.search,
                  onChanged: _searchChanged,
                ),
              ),
              const SizedBox(width: SnaparaSpace.sm),
              SnaparaIconButton(
                label: s.showcaseFilters,
                icon: Icons.tune_rounded,
                selected: _pose != null,
                onPressed: _filter,
              ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Semantics(
            liveRegion: _selecting,
            child: Text(
              _selecting
                  ? s.labSelectedCount(_selected.length)
                  : s.showcaseThumbnailNotice,
              style: context.metadata,
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(CapturedPhoto photo) {
    final context = this.context;
    final date = photo.takenAt.toLocal();
    return _PhotoTile(
      key: ValueKey(photo.id),
      image: _VaultImage(
        id: photo.thumbnail,
        library: widget.library,
        archiveOriginal: photo.id,
      ),
      label: context.poseLabels[photo.pose]!,
      detail: TimeOfDay.fromDateTime(date).format(context),
      selected: _selecting ? _selected.contains(photo.id) : null,
      onTap: () => _open(photo),
    );
  }

  Widget _empty(BuildContext context) {
    final s = context.words;
    if (_paused || (_failed && _photos.isEmpty)) {
      return SnaparaState(
        kind: SnaparaStateKind.error,
        title: _paused ? s.labLibraryPaused : s.labLibraryFailed,
        action: SnaparaAction(
          label: s.labRetry,
          onPressed: () => _load(reset: true),
        ),
      );
    }
    if (_loading) {
      return SnaparaState(
        kind: SnaparaStateKind.loading,
        title: s.labLibraryLoading,
      );
    }
    if (_photos.isEmpty) {
      return SnaparaState(
        kind: SnaparaStateKind.empty,
        title: s.showcaseNoPhotos,
        message: s.showcaseEmptyPhotoMessage,
        action: SnaparaAction(
          label: s.labLibraryAdd,
          icon: Icons.add_rounded,
          onPressed: _addPhotos,
        ),
      );
    }
    return SnaparaState(
      kind: SnaparaStateKind.empty,
      title: s.showcaseNoResults,
      message: s.labNoMatchesBody,
      action: SnaparaAction(
        label: s.showcaseClear,
        kind: SnaparaActionStyle.secondary,
        onPressed: () {
          _search.clear();
          _pose = null;
          _searchChanged();
        },
      ),
    );
  }
}

class _VaultImage extends StatefulWidget {
  const _VaultImage({
    required this.id,
    required this.library,
    this.original = false,
    this.archiveOriginal,
    this.ghost = false,
  });

  final String? id;
  final CaptureLibrary library;
  final bool original;
  final String? archiveOriginal;
  final bool ghost;

  @override
  State<_VaultImage> createState() => _VaultImageState();
}

class _VaultImageState extends State<_VaultImage> with WidgetsBindingObserver {
  ImageProvider<Object>? _image;
  int _generation = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant _VaultImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        oldWidget.archiveOriginal != widget.archiveOriginal ||
        oldWidget.library != widget.library) {
      _clear();
      unawaited(_load());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      setState(_clear);
    }
  }

  void _clear() {
    ++_generation;
    if (_image case final image?) unawaited(image.evict());
    _image = null;
    _loading = false;
  }

  Future<void> _load() async {
    final id = widget.id;
    final archiveId = widget.archiveOriginal;
    final library = widget.library;
    if (id == null && (archiveId == null || library is! NativeMediaLibrary)) {
      return;
    }
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final bytes = archiveId != null && library is NativeMediaLibrary
          ? await library.archiveThumbnail(archiveId)
          : await library.read(id!);
      if (!mounted || generation != _generation) return;
      final encoded = MemoryImage(bytes);
      setState(
        () => _image = widget.original
            ? encoded
            : ResizeImage(encoded, width: 512),
      );
    } catch (_) {
      // This state displays an unavailable tile or an explicit retry in detail.
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_image case final image?) {
      return Image(
        image: image,
        fit: widget.original || widget.ghost ? BoxFit.contain : BoxFit.cover,
        semanticLabel: widget.original
            ? context.words.showcaseOriginalFile
            : null,
      );
    }
    if (widget.original) {
      return Center(
        child: _loading
            ? Text(
                context.words.labReadingOriginal,
                style: context.secondaryText,
              )
            : SnaparaAction(
                label: context.words.labRetry,
                onPressed: _load,
                kind: SnaparaActionStyle.secondary,
              ),
      );
    }
    if (widget.ghost) return const SizedBox.shrink();
    return Center(
      child: _loading
          ? Semantics(
              label: context.words.labLibraryLoading,
              child: const Icon(Icons.image_outlined),
            )
          : IconButton(
              tooltip: context.words.showcasePhotoUnavailable,
              onPressed: _load,
              icon: const Icon(Icons.broken_image_outlined),
            ),
    );
  }
}
