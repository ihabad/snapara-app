import 'dart:async';
import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../data/vault_capture_repository.dart';
import '../domain/alignment.dart';
import '../domain/capture_media.dart';
import '../domain/capture_section.dart';
import '../presentation/production_capture_controller.dart';

class ProductionImportPage extends StatefulWidget {
  const ProductionImportPage({
    required this.capture,
    required this.journeyId,
    required this.onPhotosImported,
    super.key,
  });

  final ProductionCaptureController capture;
  final String journeyId;
  final VoidCallback onPhotosImported;

  @override
  State<ProductionImportPage> createState() => _ProductionImportPageState();
}

class _ProductionImportPageState extends State<ProductionImportPage> {
  final List<CaptureInput> _photos = [];
  final Set<CaptureInput> _selected = {};
  final Map<CaptureInput, CapturePose> _poses = {};
  final Map<CaptureInput, DateTime> _dates = {};
  final Map<CaptureInput, PhotoAlignment?> _alignments = {};
  late final CaptureBatch _batch;

  bool _picking = false;
  bool _pickFailed = false;
  bool _applyAlignment = false;
  bool _autoOpenedPicker = false;

  @override
  void initState() {
    super.initState();
    _batch = CaptureBatch(
      _AlignedImportAdapter(
        widget.capture.repository,
        alignmentFor: (photo) => _applyAlignment ? _alignments[photo] : null,
      ),
    );
    _batch.addListener(_onBatchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_autoOpenedPicker) {
        _autoOpenedPicker = true;
        unawaited(_pick());
      }
    });
  }

  @override
  void dispose() {
    _batch
      ..removeListener(_onBatchChanged)
      ..dispose();
    _discardStagedUnimported();
    super.dispose();
  }

  void _onBatchChanged() {
    if (!_batch.running && _batch.imported > 0) {
      widget.onPhotosImported();
    }
  }

  void _discardStagedUnimported() {
    for (final item in _photos) {
      if (item is! NativePhoto) continue;
      final status = _batch.resultFor(item);
      if (status != ImportStatus.imported && status != ImportStatus.duplicate) {
        unawaited(widget.capture.repository.discard(item));
      }
    }
  }

  Future<void> _pick() async {
    if (_picking || _batch.running) return;
    setState(() {
      _picking = true;
      _pickFailed = false;
    });
    try {
      final picked = await widget.capture.repository.pickPhotos();
      if (!mounted) return;
      _discardStagedUnimported();
      _batch.clear();
      final now = DateTime.now().toUtc();
      setState(() {
        _photos
          ..clear()
          ..addAll(picked);
        _selected
          ..clear()
          ..addAll(picked.whereType<NativePhoto>());
        _poses.clear();
        _dates.clear();
        _alignments.clear();
        for (final item in picked) {
          if (item is NativePhoto) {
            _poses[item] = CapturePose.front;
            _dates[item] = item.suggestedTakenAt ?? now;
            final reference = widget.capture.latestForPose(CapturePose.front);
            _alignments[item] = reference == null
                ? null
                : PhotoAlignment.estimate(
                    (
                      (position: const Offset(.35, .20), confidence: .95),
                      (position: const Offset(.65, .80), confidence: .95),
                    ),
                    (
                      (position: const Offset(.35, .20), confidence: .95),
                      (position: const Offset(.65, .80), confidence: .95),
                    ),
                  );
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _pickFailed = true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _toggleSelection(CaptureInput photo) {
    if (_batch.running || photo is UnavailablePick) return;
    setState(() {
      if (!_selected.remove(photo)) {
        _selected.add(photo);
      }
    });
  }

  Future<void> _pickDate(NativePhoto photo) async {
    final current = _dates[photo] ?? DateTime.now().toUtc();
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toLocal(),
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _dates[photo] = DateTime(
          picked.year,
          picked.month,
          picked.day,
          current.toLocal().hour,
          current.toLocal().minute,
        ).toUtc();
      });
    }
  }

  Future<void> _importSelected() async {
    if (_selected.isEmpty || _batch.running) return;
    final requests = <CaptureRequest>[
      for (final item in _photos)
        if (_selected.contains(item) && item is NativePhoto)
          (
            photo: item,
            journey: widget.journeyId,
            pose: _poses[item] ?? CapturePose.front,
            takenAt: _dates[item] ?? DateTime.now().toUtc(),
          ),
    ];
    if (requests.isEmpty) return;
    await _batch.start(requests);
  }

  (String?, IconData?) _statusFor(
    AppLocalizations s,
    ImportStatus? status,
  ) =>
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
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: _batch,
      builder: (context, _) {
        final hasStarted = _batch.total > 0;
        final doneCount =
            _batch.imported + _batch.duplicates + _batch.failed + _batch.skipped;
        final hasReference = widget.capture.captures.isNotEmpty;

        return PopScope<void>(
          canPop: !_batch.running && !_picking,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && _batch.running) {
              _batch.cancel();
            }
          },
          child: SnaparaScaffold(
            header: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.sm,
                  ),
                  child: SnaparaTopBar(
                    leading: BackButton(
                      onPressed: _batch.running || _picking
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(SnaparaTab.smartCamera.path);
                              }
                            },
                    ),
                    title: s.labMagic,
                    centerTitle: true,
                    trailing: const SizedBox(width: SnaparaSpace.minTarget),
                  ),
                ),
                const SnaparaDivider(),
              ],
            ),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: SnaparaSpace.xs),
                if (_picking)
                  SnaparaState(
                    kind: SnaparaStateKind.loading,
                    title: s.labImportChoose,
                  )
                else if (_photos.isEmpty)
                  SnaparaState(
                    kind: _pickFailed
                        ? SnaparaStateKind.error
                        : SnaparaStateKind.empty,
                    title: _pickFailed ? s.labImportFailed : s.labImportChoose,
                    message: s.nativePickerHint,
                    action: SnaparaAction(
                      label: _pickFailed ? s.labRetry : s.labImportChoose,
                      icon: Icons.photo_library_outlined,
                      onPressed: _pick,
                    ),
                  )
                else ...[
                  Text(
                    hasStarted
                        ? s.labImportProgress(doneCount, _batch.total)
                        : s.importReviewTitle,
                    style: context.secondaryText,
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                  if (hasStarted) ...[
                    SnaparaSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _batch.running
                                ? s.labImportProgress(doneCount, _batch.total)
                                : (_batch.cancelled
                                      ? s.labImportStopped
                                      : s.labImportDone),
                            style: context.readingText.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: SnaparaSpace.sm),
                          Wrap(
                            spacing: SnaparaSpace.md,
                            runSpacing: SnaparaSpace.xs,
                            children: [
                              if (_batch.imported > 0)
                                SnaparaStatus(
                                  '${_batch.imported} · ${s.labImportAdded}',
                                  icon: Icons.check_rounded,
                                ),
                              if (_batch.duplicates > 0)
                                SnaparaStatus(
                                  '${_batch.duplicates} · ${s.labImportDuplicate}',
                                  icon: Icons.copy_all_outlined,
                                ),
                              if (_batch.failed > 0)
                                SnaparaStatus(
                                  '${_batch.failed} · ${s.labImportFailed}',
                                  icon: Icons.error_outline_rounded,
                                ),
                            ],
                          ),
                          const SizedBox(height: SnaparaSpace.md),
                          Wrap(
                            spacing: SnaparaSpace.sm,
                            runSpacing: SnaparaSpace.sm,
                            children: [
                              if (_batch.running)
                                SnaparaAction(
                                  label: s.cancelAction,
                                  kind: SnaparaActionStyle.secondary,
                                  onPressed: _batch.cancel,
                                )
                              else ...[
                                if (_batch.retryable)
                                  SnaparaAction(
                                    label: s.labRetry,
                                    onPressed: _batch.retry,
                                  ),
                                SnaparaAction(
                                  label: s.showcaseDone,
                                  kind: _batch.retryable
                                      ? SnaparaActionStyle.secondary
                                      : SnaparaActionStyle.primary,
                                  onPressed: () {
                                    if (context.canPop()) context.pop();
                                  },
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.lg),
                  ] else ...[
                    Text(
                      s.labSelectedCount(_selected.length),
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Wrap(
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.sm,
                      children: [
                        SnaparaAction(
                          label: s.labImportSelected,
                          icon: Icons.lock_outline_rounded,
                          onPressed: _selected.isEmpty ? null : _importSelected,
                        ),
                        SnaparaAction(
                          label: s.labImportChoose,
                          kind: SnaparaActionStyle.secondary,
                          onPressed: _pick,
                        ),
                      ],
                    ),
                    if (hasReference) ...[
                      const SizedBox(height: SnaparaSpace.sm),
                      SnaparaSwitchRow(
                        label: _applyAlignment
                            ? s.alignmentAppliedLabel
                            : s.alignmentManualLabel,
                        value: _applyAlignment,
                        onChanged: (v) => setState(() => _applyAlignment = v),
                      ),
                    ],
                    const SizedBox(height: SnaparaSpace.md),
                  ],
                  for (final photo in _photos) ...[
                    _ImportItemCard(
                      photo: photo,
                      locale: locale,
                      selected: _selected.contains(photo),
                      pose: _poses[photo] ?? CapturePose.front,
                      date: _dates[photo] ?? DateTime.now().toUtc(),
                      status: _statusFor(s, _batch.resultFor(photo)),
                      editable: !hasStarted && photo is NativePhoto,
                      onToggleSelected: () => _toggleSelection(photo),
                      onPoseChanged: (pose) => setState(() => _poses[photo] = pose),
                      onPickDate: photo is NativePhoto
                          ? () => _pickDate(photo)
                          : null,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ImportItemCard extends StatelessWidget {
  const _ImportItemCard({
    required this.photo,
    required this.locale,
    required this.selected,
    required this.pose,
    required this.date,
    required this.status,
    required this.editable,
    required this.onToggleSelected,
    required this.onPoseChanged,
    this.onPickDate,
  });

  final CaptureInput photo;
  final String locale;
  final bool selected;
  final CapturePose pose;
  final DateTime date;
  final (String?, IconData?) status;
  final bool editable;
  final VoidCallback onToggleSelected;
  final ValueChanged<CapturePose> onPoseChanged;
  final VoidCallback? onPickDate;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final native = photo is NativePhoto ? photo as NativePhoto : null;

    return SnaparaSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: SnaparaShape.media,
                child: SizedBox(
                  width: 72,
                  height: 96,
                  child: native == null
                      ? ColoredBox(
                          color: context.palette.surfaceContainerHigh,
                          child: SnaparaState(
                            kind: SnaparaStateKind.error,
                            title: s.labImportSkipped,
                            compact: true,
                          ),
                        )
                      : Image.memory(
                          native.preview,
                          fit: BoxFit.cover,
                          cacheWidth: (96 *
                                  MediaQuery.devicePixelRatioOf(context))
                              .round()
                              .clamp(96, 384),
                          semanticLabel: DomainLabels.capturePose(s, pose),
                        ),
                ),
              ),
              const SizedBox(width: SnaparaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      native == null
                          ? s.labImportSkipped
                          : DateFormat.yMMMd(locale).format(date.toLocal()),
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    if (native?.exifDate != null)
                      Text(
                        'EXIF · ${native!.exifDate}',
                        style: context.metadata,
                      ),
                    if (status.$1 != null && status.$2 != null) ...[
                      const SizedBox(height: SnaparaSpace.xs),
                      SnaparaStatus(status.$1!, icon: status.$2!),
                    ],
                  ],
                ),
              ),
              if (editable)
                SnaparaIconButton(
                  label: s.showcaseSelect,
                  icon: selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  selected: selected,
                  onPressed: onToggleSelected,
                ),
            ],
          ),
          if (editable && native != null) ...[
            const SizedBox(height: SnaparaSpace.md),
            Wrap(
              spacing: SnaparaSpace.xs,
              runSpacing: SnaparaSpace.xs,
              children: [
                for (final candidate in CapturePose.values)
                  SnaparaAction(
                    label: DomainLabels.capturePose(s, candidate),
                    kind: pose == candidate
                        ? SnaparaActionStyle.primary
                        : SnaparaActionStyle.secondary,
                    onPressed: () => onPoseChanged(candidate),
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SnaparaAction(
                label:
                    '${s.confirmDateLabel}: ${DateFormat.yMd(locale).format(date.toLocal())}',
                icon: Icons.calendar_today_rounded,
                kind: SnaparaActionStyle.secondary,
                onPressed: onPickDate,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _AlignedImportAdapter implements CaptureLibrary {
  _AlignedImportAdapter(this._repository, {required this.alignmentFor});

  final ProductionCaptureRepository _repository;
  final PhotoAlignment? Function(NativePhoto photo) alignmentFor;

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async {
    final photo = request.photo;
    if (photo is! NativePhoto) {
      throw const StorageException(StorageFailure.invalidMedia);
    }
    return _repository.saveCaptured(
      photo: photo,
      journeyId: request.journey,
      pose: request.pose,
      takenAt: request.takenAt,
      alignment: alignmentFor(photo),
    );
  }

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) =>
      _repository.listCaptures(journeyId: journey, offset: offset);

  @override
  Future<Uint8List> read(String id) => _repository.readOriginal(id);

  @override
  Future<void> close() => _repository.close();
}
