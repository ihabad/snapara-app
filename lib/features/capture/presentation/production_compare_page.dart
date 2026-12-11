import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/capture_media.dart';
import '../presentation/production_capture_controller.dart';

enum _CompareMode { slider, sideBySide, ghost, multiDate }

class ProductionComparePage extends StatefulWidget {
  const ProductionComparePage({
    required this.capture,
    required this.journeyId,
    this.journeyStartDate,
    super.key,
  });

  final ProductionCaptureController capture;
  final String journeyId;
  final DateTime? journeyStartDate;

  @override
  State<ProductionComparePage> createState() => _ProductionComparePageState();
}

class _ProductionComparePageState extends State<ProductionComparePage> {
  _CompareMode _mode = _CompareMode.slider;
  double _split = 0.5;
  double _ghostOpacity = 0.45;
  String? _beforeId;
  String? _afterId;
  final List<String> _multiIds = [];

  @override
  void initState() {
    super.initState();
    _seedSelections();
  }

  void _seedSelections() {
    final captures = widget.capture.captures;
    if (captures.length < 2) return;
    final chronological = [...captures]
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    final selected = [
      for (final id in widget.capture.compareIds)
        if (captures.any((c) => c.id == id)) id,
    ];
    if (selected.length >= 2) {
      final chosen = chronological
          .where((c) => selected.contains(c.id))
          .toList(growable: false);
      _beforeId = chosen.first.id;
      _afterId = chosen.last.id;
      _multiIds
        ..clear()
        ..addAll(chosen.take(4).map((c) => c.id));
    } else {
      _beforeId = chronological.first.id;
      _afterId = chronological.last.id;
      _multiIds
        ..clear()
        ..addAll(chronological.take(4).map((c) => c.id));
    }
  }

  int _dayNumber(CapturedPhoto photo, DateTime earliest) {
    final anchor = widget.journeyStartDate ?? earliest;
    final start = DateTime(anchor.toLocal().year, anchor.toLocal().month, anchor.toLocal().day);
    final shot = DateTime(
      photo.takenAt.toLocal().year,
      photo.takenAt.toLocal().month,
      photo.takenAt.toLocal().day,
    );
    final diff = shot.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  Future<void> _pickFrame({required bool isBefore}) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final captures = [...widget.capture.captures]
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    if (captures.isEmpty) return;
    final earliest = captures.first.takenAt;
    final currentId = isBefore ? _beforeId : _afterId;

    await showSnaparaSheet<void>(
      context,
      title: s.confirmDateLabel,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => SnaparaGroup(
        surface: false,
        rows: [
          for (final item in captures)
            SnaparaRow(
              icon: item.id == currentId
                  ? Icons.check_rounded
                  : Icons.photo_outlined,
              title:
                  '${s.journeyDayOpenEnded(_dayNumber(item, earliest))} · ${DateFormat.yMMMd(locale).format(item.takenAt.toLocal())}',
              subtitle: DomainLabels.capturePose(s, item.pose),
              onTap: () {
                setState(() {
                  if (isBefore) {
                    _beforeId = item.id;
                  } else {
                    _afterId = item.id;
                  }
                });
                Navigator.pop(sheetContext);
              },
            ),
        ],
      ),
    );
  }

  void _toggleMultiId(String id) {
    setState(() {
      if (_multiIds.contains(id)) {
        if (_multiIds.length > 2) {
          _multiIds.remove(id);
        }
      } else if (_multiIds.length < 4) {
        _multiIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.capture,
      builder: (context, _) {
        final chronological = [...widget.capture.captures]
          ..sort((a, b) => a.takenAt.compareTo(b.takenAt));

        if (chronological.length < 2) {
          return SnaparaScaffold(
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) context.pop();
                    },
                  ),
                ),
                SnaparaHeading(s.showcaseCompare, page: true),
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.showcaseCompare,
                  message: s.compareSelectDatesHint,
                  action: SnaparaAction(
                    label: s.showcaseLibrary,
                    onPressed: () => context.push('/capture/archive'),
                  ),
                ),
              ],
            ),
          );
        }

        final earliest = chronological.first.takenAt;
        final before = chronological.firstWhere(
          (c) => c.id == _beforeId,
          orElse: () => chronological.first,
        );
        final after = chronological.firstWhere(
          (c) => c.id == _afterId,
          orElse: () => chronological.last,
        );
        final activeMulti = [
          for (final id in _multiIds)
            if (chronological.any((c) => c.id == id))
              chronological.firstWhere((c) => c.id == id),
        ];
        final multiFrames = activeMulti.length >= 2
            ? activeMulti
            : chronological.take(4).toList(growable: false);

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaTopBar(
                leading: BackButton(
                  onPressed: () {
                    if (context.canPop()) context.pop();
                  },
                ),
                trailing: SnaparaIconButton(
                  label: s.showcaseLibrary,
                  icon: Icons.photo_library_outlined,
                  onPressed: () => context.push('/capture/archive'),
                ),
              ),
              SnaparaHeading(s.showcaseCompare, page: true),
              const SizedBox(height: SnaparaSpace.xs),
              Text(s.showcaseCompareNotice, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSegments<_CompareMode>(
                choices: {
                  _CompareMode.slider: s.showcaseSlider,
                  _CompareMode.sideBySide: s.showcaseSideBySide,
                  _CompareMode.ghost: s.showcaseGhost,
                  _CompareMode.multiDate: s.compareMultiDateMode,
                },
                value: _mode,
                onChanged: (next) => setState(() => _mode = next),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              if (_mode != _CompareMode.multiDate) ...[
                Wrap(
                  spacing: SnaparaSpace.sm,
                  runSpacing: SnaparaSpace.sm,
                  children: [
                    SnaparaAction(
                      label:
                          '${s.journeyDayOpenEnded(_dayNumber(before, earliest))} · ${DateFormat.MMMd(locale).format(before.takenAt.toLocal())}',
                      icon: Icons.looks_one_outlined,
                      kind: SnaparaActionStyle.secondary,
                      onPressed: () => _pickFrame(isBefore: true),
                    ),
                    SnaparaAction(
                      label:
                          '${s.journeyDayOpenEnded(_dayNumber(after, earliest))} · ${DateFormat.MMMd(locale).format(after.takenAt.toLocal())}',
                      icon: Icons.looks_two_outlined,
                      kind: SnaparaActionStyle.secondary,
                      onPressed: () => _pickFrame(isBefore: false),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
              ],
              switch (_mode) {
                _CompareMode.slider => _SliderComparisonView(
                  before: before,
                  after: after,
                  capture: widget.capture,
                  split: _split,
                  beforeLabel:
                      '${s.journeyDayOpenEnded(_dayNumber(before, earliest))} · ${DateFormat.MMMd(locale).format(before.takenAt.toLocal())}',
                  afterLabel:
                      '${s.journeyDayOpenEnded(_dayNumber(after, earliest))} · ${DateFormat.MMMd(locale).format(after.takenAt.toLocal())}',
                  onSplitChanged: (v) =>
                      setState(() => _split = v.clamp(0.05, 0.95)),
                ),
                _CompareMode.sideBySide => _SideBySideView(
                  before: before,
                  after: after,
                  capture: widget.capture,
                  beforeLabel:
                      '${s.journeyDayOpenEnded(_dayNumber(before, earliest))} · ${DateFormat.yMMMd(locale).format(before.takenAt.toLocal())}',
                  afterLabel:
                      '${s.journeyDayOpenEnded(_dayNumber(after, earliest))} · ${DateFormat.yMMMd(locale).format(after.takenAt.toLocal())}',
                ),
                _CompareMode.ghost => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: .75,
                      child: ClipRRect(
                        borderRadius: SnaparaShape.media,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            VaultPhotoThumbnail(
                              capture: before,
                              controller: widget.capture,
                              semanticLabel: DateFormat.yMMMd(locale).format(
                                before.takenAt.toLocal(),
                              ),
                            ),
                            Opacity(
                              opacity: _ghostOpacity,
                              child: VaultPhotoThumbnail(
                                capture: after,
                                controller: widget.capture,
                                semanticLabel: DateFormat.yMMMd(locale).format(
                                  after.takenAt.toLocal(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaSlider(
                      label: s.showcaseGhost,
                      value: _ghostOpacity,
                      onChanged: (v) => setState(() => _ghostOpacity = v),
                    ),
                  ],
                ),
                _CompareMode.multiDate => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: SnaparaSpace.xs,
                      runSpacing: SnaparaSpace.xs,
                      children: [
                        for (final item in chronological)
                          SnaparaAction(
                            label:
                                '${s.journeyDayOpenEnded(_dayNumber(item, earliest))} · ${DateFormat.MMMd(locale).format(item.takenAt.toLocal())}',
                            kind: _multiIds.contains(item.id)
                                ? SnaparaActionStyle.primary
                                : SnaparaActionStyle.secondary,
                            onPressed: () => _toggleMultiId(item.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaPhotoGrid(
                      tiles: [
                        for (final item in multiFrames)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: SnaparaShape.media,
                                child: AspectRatio(
                                  aspectRatio: .75,
                                  child: VaultPhotoThumbnail(
                                    capture: item,
                                    controller: widget.capture,
                                    semanticLabel:
                                        '${s.journeyDayOpenEnded(_dayNumber(item, earliest))} · ${DomainLabels.capturePose(s, item.pose)}',
                                  ),
                                ),
                              ),
                              const SizedBox(height: SnaparaSpace.xs),
                              Text(
                                '${s.journeyDayOpenEnded(_dayNumber(item, earliest))} · ${DomainLabels.capturePose(s, item.pose)}',
                                style: context.secondaryText.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                DateFormat.yMMMd(locale).format(
                                  item.takenAt.toLocal(),
                                ),
                                style: context.metadata,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              },
              const SizedBox(height: SnaparaSpace.md),
              Text(s.showcaseCompareHint, style: context.metadata),
            ],
          ),
        );
      },
    );
  }
}

class _SliderComparisonView extends StatelessWidget {
  const _SliderComparisonView({
    required this.before,
    required this.after,
    required this.capture,
    required this.split,
    required this.beforeLabel,
    required this.afterLabel,
    required this.onSplitChanged,
  });

  final CapturedPhoto before;
  final CapturedPhoto after;
  final ProductionCaptureController capture;
  final double split;
  final String beforeLabel;
  final String afterLabel;
  final ValueChanged<double> onSplitChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final pct = (split * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: .75,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dividerX = constraints.maxWidth * split;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  if (constraints.maxWidth <= 0) return;
                  onSplitChanged(
                    details.localPosition.dx / constraints.maxWidth,
                  );
                },
                child: ClipRRect(
                  borderRadius: SnaparaShape.media,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VaultPhotoThumbnail(
                        capture: after,
                        controller: capture,
                        semanticLabel: afterLabel,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ClipRect(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: split,
                            child: VaultPhotoThumbnail(
                              capture: before,
                              controller: capture,
                              semanticLabel: beforeLabel,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: dividerX - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: context.palette.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Row(
          children: [
            SnaparaIconButton(
              label: '${s.showcaseComparisonPosition} -5%',
              icon: Icons.chevron_left_rounded,
              onPressed: () => onSplitChanged(split - 0.05),
            ),
            Expanded(
              child: SnaparaSlider(
                label: '${s.showcaseComparisonPosition} $pct%',
                value: split,
                onChanged: onSplitChanged,
              ),
            ),
            SnaparaIconButton(
              label: '${s.showcaseComparisonPosition} +5%',
              icon: Icons.chevron_right_rounded,
              onPressed: () => onSplitChanged(split + 0.05),
            ),
          ],
        ),
      ],
    );
  }
}

class _SideBySideView extends StatelessWidget {
  const _SideBySideView({
    required this.before,
    required this.after,
    required this.capture,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final CapturedPhoto before;
  final CapturedPhoto after;
  final ProductionCaptureController capture;
  final String beforeLabel;
  final String afterLabel;

  @override
  Widget build(BuildContext context) {
    Widget frame(CapturedPhoto item, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: SnaparaShape.media,
          child: AspectRatio(
            aspectRatio: .75,
            child: VaultPhotoThumbnail(
              capture: item,
              controller: capture,
              semanticLabel: label,
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(label, style: context.metadata),
      ],
    );

    if (context.expandedText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          frame(before, beforeLabel),
          const SizedBox(height: SnaparaSpace.md),
          frame(after, afterLabel),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: frame(before, beforeLabel)),
        const SizedBox(width: SnaparaSpace.md),
        Expanded(child: frame(after, afterLabel)),
      ],
    );
  }
}
