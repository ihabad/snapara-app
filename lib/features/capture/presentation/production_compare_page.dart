import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/capture_media.dart';
import '../presentation/production_capture_controller.dart';

enum CompareVisualMode { slider, sideBySide, ghost, multiDate }

class InlinePoseCompareCard extends StatefulWidget {
  const InlinePoseCompareCard({
    required this.capture,
    required this.onOpenCompare,
    required this.onOpenCapture,
    required this.onOpenImport,
    this.journeyStartDate,
    super.key,
  });

  final ProductionCaptureController capture;
  final DateTime? journeyStartDate;
  final VoidCallback onOpenCompare;
  final VoidCallback onOpenCapture;
  final VoidCallback onOpenImport;

  @override
  State<InlinePoseCompareCard> createState() => _InlinePoseCompareCardState();
}

class _InlinePoseCompareCardState extends State<InlinePoseCompareCard> {
  CapturePose _pose = CapturePose.front;
  CompareVisualMode _mode = CompareVisualMode.slider;
  double _split = 0.5;
  double _ghostOpacity = 0.45;

  int _dayNumber(CapturedPhoto photo, DateTime earliest) {
    final anchor = widget.journeyStartDate ?? earliest;
    final start = DateTime(
      anchor.toLocal().year,
      anchor.toLocal().month,
      anchor.toLocal().day,
    );
    final shot = DateTime(
      photo.takenAt.toLocal().year,
      photo.takenAt.toLocal().month,
      photo.takenAt.toLocal().day,
    );
    final diff = shot.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  String _modeLabel(AppLocalizations s, CompareVisualMode mode) => switch (mode) {
    CompareVisualMode.slider => s.showcaseSlider,
    CompareVisualMode.sideBySide => s.showcaseSideBySide,
    CompareVisualMode.ghost => s.progressOverlayMode,
    CompareVisualMode.multiDate => s.compareMultiDateMode,
  };

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.capture,
      builder: (context, _) {
        final chronological = widget.capture.captures
            .where((c) => c.pose == _pose)
            .toList(growable: false)
          ..sort((a, b) => a.takenAt.compareTo(b.takenAt));

        final earliest = widget.capture.captures.isEmpty
            ? DateTime.now()
            : (widget.capture.captures.toList(growable: false)
                    ..sort((a, b) => a.takenAt.compareTo(b.takenAt)))
                  .first
                  .takenAt;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.surfaceContainerLow,
            borderRadius: SnaparaShape.surface,
            border: Border.all(
              color: context.palette.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsiveSectionHeader(
                  title: SnaparaHeading(s.progressComparePosesTitle),
                  action: SnaparaAction(
                    label: s.showcaseCompare,
                    icon: Icons.open_in_full_rounded,
                    kind: SnaparaActionStyle.plain,
                    onPressed: widget.onOpenCompare,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Wrap(
                  spacing: SnaparaSpace.xs + 2,
                  runSpacing: SnaparaSpace.xs + 2,
                  children: [
                    for (final mode in const [
                      CompareVisualMode.slider,
                      CompareVisualMode.sideBySide,
                      CompareVisualMode.ghost,
                    ])
                      _CompareFilterPill(
                        label: _modeLabel(s, mode),
                        selected: _mode == mode,
                        onTap: () => setState(() => _mode = mode),
                      ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
                Wrap(
                  spacing: SnaparaSpace.xs + 2,
                  runSpacing: SnaparaSpace.xs + 2,
                  children: [
                    for (final pose in CapturePose.values)
                      _CompareFilterPill(
                        label: DomainLabels.capturePose(s, pose),
                        selected: _pose == pose,
                        onTap: () => setState(() => _pose = pose),
                      ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
                if (chronological.length < 2)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.palette.surfaceContainerLowest,
                      borderRadius: SnaparaShape.control,
                      border: Border.all(
                        color: context.palette.outlineVariant.withValues(
                          alpha: 0.65,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(SnaparaSpace.lg),
                      child: Column(
                        children: [
                          Icon(
                            Icons.compare_outlined,
                            size: 28,
                            color: context.palette.onSurfaceVariant,
                          ),
                          const SizedBox(height: SnaparaSpace.sm),
                          Text(
                            s.compareNeedMoreForPose,
                            textAlign: TextAlign.center,
                            style: context.secondaryText,
                          ),
                          const SizedBox(height: SnaparaSpace.md),
                          Wrap(
                            spacing: SnaparaSpace.sm,
                            runSpacing: SnaparaSpace.sm,
                            alignment: WrapAlignment.center,
                            children: [
                              SnaparaAction(
                                label: s.showcaseCapture,
                                icon: Icons.camera_alt_outlined,
                                onPressed: widget.onOpenCapture,
                              ),
                              SnaparaAction(
                                label: s.labMagic,
                                icon: Icons.photo_library_outlined,
                                kind: SnaparaActionStyle.secondary,
                                onPressed: widget.onOpenImport,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  () {
                    final before = chronological.first;
                    final after = chronological.last;
                    final beforeDay = s.journeyDayOpenEnded(
                      _dayNumber(before, earliest),
                    );
                    final afterDay = s.journeyDayOpenEnded(
                      _dayNumber(after, earliest),
                    );
                    return switch (_mode) {
                      CompareVisualMode.slider => CompareSliderFrame(
                        before: before,
                        after: after,
                        capture: widget.capture,
                        split: _split,
                        aspectRatio: 1.15,
                        beforeLabel: beforeDay,
                        afterLabel: afterDay,
                        onSplitChanged: (v) =>
                            setState(() => _split = v.clamp(0.05, 0.95)),
                      ),
                      CompareVisualMode.sideBySide => _SideBySideView(
                        before: before,
                        after: after,
                        capture: widget.capture,
                        beforeLabel: beforeDay,
                        afterLabel: afterDay,
                      ),
                      CompareVisualMode.ghost || CompareVisualMode.multiDate =>
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AspectRatio(
                              aspectRatio: 1.15,
                              child: ClipRRect(
                                borderRadius: SnaparaShape.control,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    VaultPhotoThumbnail(
                                      capture: before,
                                      controller: widget.capture,
                                      semanticLabel: beforeDay,
                                    ),
                                    Opacity(
                                      opacity: _ghostOpacity,
                                      child: VaultPhotoThumbnail(
                                        capture: after,
                                        controller: widget.capture,
                                        semanticLabel: afterDay,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: SnaparaSpace.xs),
                            SnaparaSlider(
                              label: s.showcaseGhost,
                              value: _ghostOpacity,
                              onChanged: (v) =>
                                  setState(() => _ghostOpacity = v),
                            ),
                          ],
                        ),
                    };
                  }(),
                  const SizedBox(height: SnaparaSpace.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SnaparaAction(
                      label: s.showcaseComparePhotos,
                      icon: Icons.open_in_full_rounded,
                      kind: SnaparaActionStyle.plain,
                      onPressed: widget.onOpenCompare,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CompareFilterPill extends StatelessWidget {
  const _CompareFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? context.palette.surfaceContainerHighest
        : context.palette.surfaceContainerLowest;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected
                ? context.accentInk
                : context.palette.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: SnaparaSpace.sm,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: context.secondaryText.copyWith(
                    color: selected
                        ? context.palette.onSurface
                        : context.palette.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
  CompareVisualMode _mode = CompareVisualMode.slider;
  CapturePose? _poseFilter;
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

  List<CapturedPhoto> _filteredChronological() {
    final list = widget.capture.captures
        .where((c) => _poseFilter == null || c.pose == _poseFilter)
        .toList(growable: false)
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    return list;
  }

  void _seedSelections() {
    final captures = _filteredChronological();
    if (captures.length < 2) return;
    final selected = [
      for (final id in widget.capture.compareIds)
        if (captures.any((c) => c.id == id)) id,
    ];
    if (selected.length >= 2) {
      final chosen = captures
          .where((c) => selected.contains(c.id))
          .toList(growable: false);
      _beforeId = chosen.first.id;
      _afterId = chosen.last.id;
      _multiIds
        ..clear()
        ..addAll(chosen.take(4).map((c) => c.id));
    } else {
      _beforeId = captures.first.id;
      _afterId = captures.last.id;
      _multiIds
        ..clear()
        ..addAll(captures.take(4).map((c) => c.id));
    }
  }

  int _dayNumber(CapturedPhoto photo, DateTime earliest) {
    final anchor = widget.journeyStartDate ?? earliest;
    final start = DateTime(
      anchor.toLocal().year,
      anchor.toLocal().month,
      anchor.toLocal().day,
    );
    final shot = DateTime(
      photo.takenAt.toLocal().year,
      photo.takenAt.toLocal().month,
      photo.takenAt.toLocal().day,
    );
    final diff = shot.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  Future<void> _pickFrame({
    required bool isBefore,
    required List<CapturedPhoto> captures,
  }) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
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
        final allChronological = [...widget.capture.captures]
          ..sort((a, b) => a.takenAt.compareTo(b.takenAt));

        if (allChronological.length < 2) {
          return SnaparaScaffold(
            header: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.sm,
                  ),
                  child: SnaparaTopBar(
                    leading: BackButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaTab.journey.path);
                        }
                      },
                    ),
                    title: s.showcaseCompare,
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
                const SizedBox(height: SnaparaSpace.md),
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

        final chronological = _filteredChronological();
        final earliest = allChronological.first.takenAt;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(SnaparaTab.journey.path);
                      }
                    },
                  ),
                  title: s.showcaseCompare,
                  centerTitle: true,
                  trailing: SnaparaIconButton(
                    label: s.showcaseLibrary,
                    icon: Icons.photo_library_outlined,
                    onPressed: () => context.push('/capture/archive'),
                  ),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              Wrap(
                spacing: SnaparaSpace.xs,
                runSpacing: SnaparaSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.brandAccent,
                      borderRadius: SnaparaShape.pill,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        s.compareUnalteredBadge,
                        style: context.metadata.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.pureBlack,
                        ),
                      ),
                    ),
                  ),
                  Text(s.showcaseCompareNotice, style: context.secondaryText),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              Wrap(
                spacing: SnaparaSpace.xs + 2,
                runSpacing: SnaparaSpace.xs + 2,
                children: [
                  _CompareFilterPill(
                    label: s.compareAllPoses,
                    selected: _poseFilter == null,
                    onTap: () {
                      setState(() {
                        _poseFilter = null;
                        _seedSelections();
                      });
                    },
                  ),
                  for (final pose in CapturePose.values)
                    _CompareFilterPill(
                      label: DomainLabels.capturePose(s, pose),
                      selected: _poseFilter == pose,
                      onTap: () {
                        setState(() {
                          _poseFilter = pose;
                          _seedSelections();
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSegments<CompareVisualMode>(
                choices: {
                  CompareVisualMode.slider: s.showcaseSlider,
                  CompareVisualMode.sideBySide: s.showcaseSideBySide,
                  CompareVisualMode.ghost: s.showcaseGhost,
                  CompareVisualMode.multiDate: s.compareMultiDateMode,
                },
                value: _mode,
                onChanged: (next) => setState(() => _mode = next),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              if (chronological.length < 2)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.showcaseCompare,
                  message: s.compareNeedMoreForPose,
                )
              else ...[
                () {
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

                  final beforeLocal = before.takenAt.toLocal();
                  final afterLocal = after.takenAt.toLocal();
                  final sameCalendarDay =
                      beforeLocal.year == afterLocal.year &&
                      beforeLocal.month == afterLocal.month &&
                      beforeLocal.day == afterLocal.day;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_mode != CompareVisualMode.multiDate) ...[
                        Wrap(
                          spacing: SnaparaSpace.sm,
                          runSpacing: SnaparaSpace.sm,
                          children: [
                            SnaparaAction(
                              label:
                                  '${s.compareSelectBeforeLabel}: ${DateFormat.yMMMd(locale).format(beforeLocal)}',
                              icon: Icons.looks_one_outlined,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () => _pickFrame(
                                isBefore: true,
                                captures: chronological,
                              ),
                            ),
                            SnaparaAction(
                              label:
                                  '${s.compareSelectAfterLabel}: ${DateFormat.yMMMd(locale).format(afterLocal)}',
                              icon: Icons.looks_two_outlined,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () => _pickFrame(
                                isBefore: false,
                                captures: chronological,
                              ),
                            ),
                          ],
                        ),
                        if (sameCalendarDay) ...[
                          const SizedBox(height: SnaparaSpace.xs),
                          Text(
                            s.compareDistinctDatesError,
                            style: context.metadata.copyWith(
                              color: context.palette.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: SnaparaSpace.md),
                      ],
                      switch (_mode) {
                        CompareVisualMode.slider => CompareSliderFrame(
                          before: before,
                          after: after,
                          capture: widget.capture,
                          split: _split,
                          beforeLabel:
                              '${s.journeyDayOpenEnded(_dayNumber(before, earliest))} · ${DateFormat.yMMMd(locale).format(beforeLocal)}',
                          afterLabel:
                              '${s.journeyDayOpenEnded(_dayNumber(after, earliest))} · ${DateFormat.yMMMd(locale).format(afterLocal)}',
                          onSplitChanged: (v) =>
                              setState(() => _split = v.clamp(0.05, 0.95)),
                        ),
                        CompareVisualMode.sideBySide => _SideBySideView(
                          before: before,
                          after: after,
                          capture: widget.capture,
                          beforeLabel:
                              '${s.journeyDayOpenEnded(_dayNumber(before, earliest))} · ${DateFormat.yMMMd(locale).format(before.takenAt.toLocal())}',
                          afterLabel:
                              '${s.journeyDayOpenEnded(_dayNumber(after, earliest))} · ${DateFormat.yMMMd(locale).format(after.takenAt.toLocal())}',
                        ),
                        CompareVisualMode.ghost => Column(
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
                                      semanticLabel: DateFormat.yMMMd(
                                        locale,
                                      ).format(before.takenAt.toLocal()),
                                    ),
                                    Opacity(
                                      opacity: _ghostOpacity,
                                      child: VaultPhotoThumbnail(
                                        capture: after,
                                        controller: widget.capture,
                                        semanticLabel: DateFormat.yMMMd(
                                          locale,
                                        ).format(after.takenAt.toLocal()),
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
                              onChanged: (v) =>
                                  setState(() => _ghostOpacity = v),
                            ),
                          ],
                        ),
                        CompareVisualMode.multiDate => Column(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                    ],
                  );
                }(),
              ],
              const SizedBox(height: SnaparaSpace.md),
              Text(s.showcaseCompareHint, style: context.metadata),
            ],
          ),
        );
      },
    );
  }
}

class CompareSliderFrame extends StatelessWidget {
  const CompareSliderFrame({
    required this.before,
    required this.after,
    required this.capture,
    required this.split,
    required this.beforeLabel,
    required this.afterLabel,
    required this.onSplitChanged,
    this.aspectRatio = .75,
    super.key,
  });

  final CapturedPhoto before;
  final CapturedPhoto after;
  final ProductionCaptureController capture;
  final double split;
  final String beforeLabel;
  final String afterLabel;
  final ValueChanged<double> onSplitChanged;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final pct = (split * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: aspectRatio,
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
                  borderRadius: SnaparaShape.control,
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
                      Positioned(
                        left: (dividerX - 18).clamp(
                          4.0,
                          (constraints.maxWidth - 40).clamp(4.0, double.infinity),
                        ),
                        top: (constraints.maxHeight / 2) - 18,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.palette.primary,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(
                            dimension: 36,
                            child: Icon(
                              Icons.code_rounded,
                              size: 18,
                              color: context.palette.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 10,
                        bottom: 10,
                        child: _FrameCornerPill(beforeLabel),
                      ),
                      PositionedDirectional(
                        end: 10,
                        bottom: 10,
                        child: _FrameCornerPill(afterLabel),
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

class _FrameCornerPill extends StatelessWidget {
  const _FrameCornerPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xCC111113),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: context.metadata.copyWith(color: const Color(0xFFF5F5F7)),
      ),
    ),
  );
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
