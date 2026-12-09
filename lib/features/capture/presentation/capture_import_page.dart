part of 'capture_lab.dart';

class _ImportPage extends StatefulWidget {
  const _ImportPage({
    required this.library,
    required this.journey,
    required this.pose,
  });

  final CaptureLibrary library;
  final String journey;
  final CapturePose pose;

  @override
  State<_ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<_ImportPage> with WidgetsBindingObserver {
  late final _batch = CaptureBatch(widget.library);
  final _selection = <SamplePhoto>{};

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
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _batch.dispose();
    super.dispose();
  }

  void _start() {
    final date = DateTime.now().toUtc();
    unawaited(
      _batch.start([
        for (final photo in _selection)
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
    setState(() {
      _batch.clear();
      _selection.clear();
    });
  }

  void _toggle(SamplePhoto photo) {
    setState(() {
      if (!_selection.remove(photo)) _selection.add(photo);
    });
  }

  String? _label(AppLocalizations s, ImportStatus? status) => switch (status) {
    null => null,
    ImportStatus.pending => s.labImportPending,
    ImportStatus.processing => s.labImportWorking,
    ImportStatus.imported => s.labImportAdded,
    ImportStatus.duplicate => s.labImportDuplicate,
    ImportStatus.failed => s.labImportFailed,
    ImportStatus.skipped => s.labImportSkipped,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _batch,
    builder: (context, _) {
      final s = context.words;
      final reviewed = _batch.total > 0;
      return PopScope<void>(
        canPop: !_batch.running,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && _batch.running) _batch.cancel();
        },
        child: _CapturePage(
          title: s.labMagic,
          onBack: _batch.running ? null : context.backToLab,
          body: _PageScroll(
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
                    for (final (index, photo) in SamplePhoto.values.indexed)
                      if (!reviewed || _batch.resultFor(photo) != null)
                        _PhotoTile(
                          key: ValueKey(photo),
                          image: Image.asset(
                            photo.asset,
                            fit: BoxFit.cover,
                            cacheWidth: 480,
                          ),
                          label:
                              '${s.showcaseSamplePhoto} ${MaterialLocalizations.of(context).formatDecimal(index + 1)}',
                          detail: _label(s, _batch.resultFor(photo)),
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
                  if (_batch.failed > 0 || _batch.skipped > 0)
                    SnaparaAction(
                      label: s.labImportRetry,
                      onPressed: _batch.retry,
                    ),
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
    final title = _batch.running
        ? s.labImportWorking
        : _batch.cancelled
        ? s.labImportStopped
        : _batch.failed == _batch.total
        ? s.labImportFailed
        : _batch.failed > 0
        ? s.labImportPartial
        : _batch.duplicates == _batch.total
        ? s.labImportDuplicate
        : s.labImportDone;
    final progress = s.labImportProgress(_batch.finished, _batch.total);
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
