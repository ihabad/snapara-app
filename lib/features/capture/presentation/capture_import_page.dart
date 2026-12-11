part of 'capture_lab.dart';

class _ImportPage extends StatefulWidget {
  const _ImportPage({
    required this.library,
    required this.journey,
    required this.pose,
    required this.nativePicker,
  });

  final CaptureLibrary library;
  final String journey;
  final CapturePose pose;
  final bool nativePicker;

  @override
  State<_ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<_ImportPage> with WidgetsBindingObserver {
  late final _batch = CaptureBatch(widget.library);
  late List<CaptureInput> _photos = widget.nativePicker
      ? []
      : SamplePhoto.values;
  final _selection = <CaptureInput>{};
  bool _choosing = false;
  bool _pickFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _batch.cancel();
      if (widget.nativePicker &&
          !_choosing &&
          !_batch.running &&
          _batch.total == 0) {
        _release();
        setState(() {
          _photos = [];
          _selection.clear();
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    _batch.dispose();
    super.dispose();
  }

  void _release() {
    final library = widget.library;
    if (library is NativeMediaLibrary) {
      for (final photo in _photos.whereType<NativePhoto>()) {
        unawaited(library.discard(photo).onError((_, _) {}));
      }
    }
  }

  Future<void> _pick() async {
    final library = widget.library;
    if (library is! NativeMediaLibrary || _choosing) return;
    _release();
    setState(() {
      _choosing = true;
      _pickFailed = false;
      _photos = [];
      _selection.clear();
      _batch.clear();
    });
    try {
      final photos = await library.pickPhotos();
      if (!mounted) {
        for (final photo in photos.whereType<NativePhoto>()) {
          unawaited(library.discard(photo).onError((_, _) {}));
        }
        return;
      }
      setState(() {
        _photos = photos;
        _selection.addAll(photos);
      });
    } catch (_) {
      if (mounted) setState(() => _pickFailed = true);
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  void _start() {
    final date = DateTime.now().toUtc();
    unawaited(
      _batch.start([
        for (final photo in _photos.where(_selection.contains))
          (
            photo: photo,
            journey: widget.journey,
            pose: widget.pose,
            takenAt: date,
          ),
      ]),
    );
  }

  void _chooseAgain() {
    if (widget.nativePicker) {
      unawaited(_pick());
      return;
    }
    setState(() {
      _batch.clear();
      _selection.clear();
    });
  }

  void _toggle(CaptureInput photo) {
    setState(() {
      if (!_selection.remove(photo)) _selection.add(photo);
    });
  }

  (String?, IconData?) _status(AppLocalizations s, ImportStatus? status) =>
      switch (status) {
        null => (null, null),
        ImportStatus.pending => (s.labImportPending, Icons.schedule_rounded),
        ImportStatus.processing => (
          s.labImportWorking,
          Icons.hourglass_top_rounded,
        ),
        ImportStatus.imported => (s.labImportAdded, Icons.check_rounded),
        ImportStatus.duplicate => (
          s.labImportDuplicate,
          Icons.copy_all_outlined,
        ),
        ImportStatus.failed => (s.labImportFailed, Icons.error_outline_rounded),
        ImportStatus.skipped => (s.labImportSkipped, Icons.skip_next_rounded),
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _batch,
    builder: (context, _) {
      final s = context.words;
      final reviewed = _batch.total > 0;
      return PopScope<void>(
        canPop: !_batch.running && !_choosing,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && _batch.running) _batch.cancel();
        },
        child: _CapturePage(
          title: s.labMagic,
          onBack: _batch.running || _choosing ? null : context.backToLab,
          body: widget.nativePicker && _photos.isEmpty
              ? _CaptureStatus(
                  icon: Icons.add_photo_alternate_outlined,
                  title: _pickFailed ? s.labImportFailed : s.labImportChoose,
                  message: s.nativePickerHint,
                  loading: _choosing,
                  action: _choosing
                      ? null
                      : SnaparaAction(
                          label: _pickFailed ? s.labRetry : s.labImportChoose,
                          onPressed: _pick,
                        ),
                )
              : _PageScroll(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (reviewed)
                        _results(context)
                      else ...[
                        SnaparaHeading(s.labImportChoose, page: true),
                        const SizedBox(height: SnaparaSpace.sm),
                        Text(s.labImportHint, style: context.secondaryText),
                        const SizedBox(height: SnaparaSpace.sm),
                        Text(
                          '${s.labPose} · ${context.poseLabels[widget.pose]}',
                          style: context.metadata,
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaPhotoGrid(
                        tiles: [
                          for (final (index, photo) in _photos.indexed)
                            if (!reviewed || _batch.resultFor(photo) != null)
                              _PhotoTile(
                                key: ValueKey(photo),
                                image: _CaptureInputImage(
                                  photo: photo,
                                  fit: BoxFit.cover,
                                ),
                                label:
                                    '${s.showcaseSamplePhoto} ${MaterialLocalizations.of(context).formatDecimal(index + 1)}',
                                detail:
                                    _status(s, _batch.resultFor(photo)).$1 ??
                                    (photo is UnavailablePick
                                        ? s.showcasePhotoUnavailable
                                        : null),
                                statusIcon: _status(
                                  s,
                                  _batch.resultFor(photo),
                                ).$2,
                                selected: reviewed
                                    ? null
                                    : _selection.contains(photo),
                                onTap: reviewed ? null : () => _toggle(photo),
                              ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.xl),
                      if (!reviewed) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            s.labSelectedCount(_selection.length),
                            style: context.secondaryText,
                          ),
                        ),
                        const SizedBox(height: SnaparaSpace.sm),
                        SnaparaAction(
                          label: s.labImportSelected,
                          onPressed: _selection.isEmpty ? null : _start,
                          kind: _selection.isEmpty
                              ? SnaparaActionStyle.secondary
                              : SnaparaActionStyle.primary,
                        ),
                      ] else if (_batch.running)
                        SnaparaAction(
                          label: s.labCancel,
                          kind: SnaparaActionStyle.secondary,
                          onPressed: _batch.cancelled ? null : _batch.cancel,
                        )
                      else ...[
                        if (_batch.retryable)
                          SnaparaAction(
                            label: s.labImportRetry,
                            onPressed: _batch.retry,
                          ),
                        if (_batch.imported > 0 || _batch.duplicates > 0) ...[
                          const SizedBox(height: SnaparaSpace.sm),
                          SnaparaAction(
                            label: s.nativeViewLibrary,
                            kind: _batch.retryable
                                ? SnaparaActionStyle.secondary
                                : SnaparaActionStyle.primary,
                            onPressed: () => context.push<void>(
                              CaptureLabScene.library.path,
                            ),
                          ),
                        ],
                        const SizedBox(height: SnaparaSpace.sm),
                        SnaparaAction(
                          label: s.labImportChoose,
                          onPressed: _chooseAgain,
                          kind: SnaparaActionStyle.secondary,
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      );
    },
  );

  Widget _results(BuildContext context) {
    final s = context.words;
    final number = MaterialLocalizations.of(context).formatDecimal;
    final title = _batch.running
        ? s.labImportWorking
        : _batch.cancelled
        ? s.nativeImportStopped
        : _batch.failed == _batch.total
        ? s.labImportFailed
        : _batch.failed > 0
        ? s.labImportPartial
        : _batch.duplicates == _batch.total
        ? s.labImportDuplicate
        : s.labImportDone;
    final progress = s.labImportProgress(_batch.finished, _batch.total);
    final counts = [
      for (final (name, value) in [
        (s.labImportAdded, _batch.imported),
        (s.labImportDuplicate, _batch.duplicates),
        (s.labImportFailed, _batch.failed),
        (s.labImportSkipped, _batch.skipped),
      ])
        '$name ${number(value)}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SnaparaHeading(title, page: true),
              const SizedBox(height: SnaparaSpace.sm),
              Text(progress, style: context.secondaryText),
              if (_batch.cancelled && _batch.imported > 0)
                Text(s.nativeSavedNotice, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.sm),
              Wrap(
                spacing: SnaparaSpace.md,
                runSpacing: SnaparaSpace.xs,
                children: [
                  for (final label in counts)
                    Text(label, style: context.metadata),
                ],
              ),
            ],
          ),
        ),
        if (_batch.running) ...[
          const SizedBox(height: SnaparaSpace.md),
          LinearProgressIndicator(value: _batch.finished / _batch.total),
        ],
      ],
    );
  }
}
