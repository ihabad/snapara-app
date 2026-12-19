import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../capture/presentation/production_compare_page.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/presentation/today_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/progress_records.dart';
import '../domain/unit_converter.dart';
import '../presentation/progress_controller.dart';
import '../presentation/progress_editors.dart';
import '../presentation/weight_trend_chart.dart';

class ProgressTabView extends StatefulWidget {
  const ProgressTabView({
    required this.journeys,
    required this.today,
    required this.progress,
    required this.preferences,
    required this.onSyncAll,
    this.isPro = false,
    this.capture,
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final ProgressController progress;
  final PreferencesController preferences;
  final VoidCallback onSyncAll;
  final bool isPro;
  final ProductionCaptureController? capture;

  @override
  State<ProgressTabView> createState() => _ProgressTabViewState();
}

class _ProgressTabViewState extends State<ProgressTabView> {
  int? _scrubIndex;

  void _cycleWeightUnit() {
    const order = [WeightUnit.kg, WeightUnit.lb];
    final current = widget.preferences.weightUnit == WeightUnit.kg
        ? WeightUnit.kg
        : WeightUnit.lb;
    final next = order[(order.indexOf(current) + 1) % order.length];
    widget.preferences.setWeightUnit(next);
  }

  void _cycleLengthUnit() {
    const order = LengthUnit.values;
    final next =
        order[(order.indexOf(widget.preferences.lengthUnit) + 1) % order.length];
    widget.preferences.setLengthUnit(next);
  }

  Future<void> _openWeightHistorySheet(
    BuildContext context,
    String journeyId,
  ) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    await showSnaparaSheet<void>(
      context,
      title: s.weightHistoryButton,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => ListenableBuilder(
        listenable: Listenable.merge([widget.progress, widget.preferences]),
        builder: (innerContext, _) {
          final items = widget.progress.allWeights.reversed.toList(
            growable: false,
          );
          return SnaparaGroup(
            rows: [
              for (final rec in items)
                SnaparaRow(
                  icon: Icons.monitor_weight_outlined,
                  title: UnitConverter.formatWeight(
                    rec.weightGrams,
                    widget.preferences.weightUnit,
                    locale: locale,
                  ),
                  subtitle: [
                    DateFormat.yMMMd(locale).format(rec.recordedAt),
                    if (rec.note != null) rec.note!,
                  ].join(' · '),
                  onTap: () async {
                    final changed = await showWeightEditorSheet(
                      innerContext,
                      controller: widget.progress,
                      journeyId: journeyId,
                      unit: widget.preferences.weightUnit,
                      defaultDate: widget.today.selectedDate,
                      editing: rec,
                    );
                    if (changed) widget.onSyncAll();
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.journeys,
        widget.progress,
        widget.preferences,
        ?widget.capture,
      ]),
      builder: (context, _) {
        final activeJourney = widget.journeys.activeJourney;
        if (activeJourney == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseProgress, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.startFirstJourneyTitle,
                message: s.startFirstJourneyBody,
                action: SnaparaAction(
                  label: s.journeyStartAction,
                  icon: Icons.add_rounded,
                  onPressed: () async {
                    await showJourneyEditorSheet(
                      context,
                      controller: widget.journeys,
                      isPro: widget.isPro,
                      preferences: widget.preferences,
                    );
                    widget.onSyncAll();
                  },
                ),
              ),
            ],
          );
        }
        if (widget.progress.loading &&
            widget.progress.allWeights.isEmpty &&
            widget.progress.allMeasurements.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseProgress, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.loading,
                title: s.workspaceLoading,
              ),
            ],
          );
        }
        if (widget.progress.error != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseProgress, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.error,
                title: s.workspaceErrorTitle,
                message: s.workspaceErrorBody,
                action: SnaparaAction(
                  label: s.labRetry,
                  onPressed: widget.progress.error == StorageFailure.locked
                      ? widget.onSyncAll
                      : () =>
                          widget.progress.load(journeyId: activeJourney.id),
                ),
              ),
            ],
          );
        }

        final weights = widget.progress.rangedWeights;
        final summary = widget.progress.weightSummary;
        final selectedIdx = weights.isEmpty
            ? 0
            : (_scrubIndex ?? weights.length - 1).clamp(0, weights.length - 1);
        final selectedRecord = weights.isEmpty ? null : weights[selectedIdx];
        final weightUnit = widget.preferences.weightUnit;
        final lengthUnit = widget.preferences.lengthUnit;
        final byMetric = widget.progress.measurementsByMetric;
        final heightRecords =
            byMetric[MeasurementMetric.height.storageKey] ??
            const <MeasurementRecord>[];
        final latestHeight = heightRecords.isEmpty ? null : heightRecords.last;
        final nonHeightEntries = [
          for (final entry in byMetric.entries)
            if (entry.key != MeasurementMetric.height.storageKey) entry,
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveSectionHeader(
              title: SnaparaHeading(s.progressCompareHeading, page: true),
              action: _CompareHeaderPill(
                label: s.showcaseCompare,
                onTap: () => context.push('/capture/compare'),
              ),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            if (widget.preferences.hideWeightTracking) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.surface,
                  border: Border.all(
                    color: context.palette.outlineVariant.withValues(
                      alpha: 0.65,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SnaparaHeading(s.weightSectionTitle),
                      const SizedBox(height: SnaparaSpace.sm),
                      Text(s.weightHiddenNotice, style: context.secondaryText),
                      const SizedBox(height: SnaparaSpace.sm),
                      Text(s.weightMedicalDisclaimer, style: context.metadata),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
            ] else ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.surface,
                  border: Border.all(
                    color: context.palette.outlineVariant.withValues(
                      alpha: 0.65,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      () {
                        final weightTitle = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: SnaparaHeading(s.progressWeightTrendTitle),
                            ),
                            if (widget.progress.allWeights.isNotEmpty)
                              SnaparaIconButton(
                                label: s.weightHistoryButton,
                                icon: Icons.list_alt_rounded,
                                onPressed: () => _openWeightHistorySheet(
                                  context,
                                  activeJourney.id,
                                ),
                              ),
                          ],
                        );
                        final weightValue =
                            (selectedRecord != null && summary != null)
                            ? Column(
                                crossAxisAlignment: context.expandedText
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.end,
                                children: [
                                  Wrap(
                                    spacing: SnaparaSpace.xs,
                                    runSpacing: SnaparaSpace.xs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        widget.progress.percentageMode
                                            ? '${((selectedRecord.weightGrams - summary.startGrams) / summary.startGrams * 100.0) >= 0 ? '+' : ''}${((selectedRecord.weightGrams - summary.startGrams) / summary.startGrams * 100.0).toStringAsFixed(1)}%'
                                            : UnitConverter.formatWeight(
                                                selectedRecord.weightGrams,
                                                weightUnit,
                                                locale: locale,
                                              ),
                                        style: context.sectionTitle.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              context.metadata.fontFeatures,
                                        ),
                                      ),
                                      _UnitPill(
                                        label: DomainLabels.weightUnitName(
                                          weightUnit,
                                        ),
                                        onTap: _cycleWeightUnit,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.progressDeltaSinceStart(
                                      UnitConverter.formatWeightDelta(
                                        summary.deltaGrams,
                                        weightUnit,
                                        locale: locale,
                                      ),
                                    ),
                                    style: context.metadata,
                                  ),
                                ],
                              )
                            : null;
                        if (context.expandedText) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              weightTitle,
                              if (weightValue != null) ...[
                                const SizedBox(height: SnaparaSpace.xs),
                                weightValue,
                              ],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: weightTitle),
                            if (weightValue != null) ...[
                              const SizedBox(width: SnaparaSpace.sm),
                              weightValue,
                            ],
                          ],
                        );
                      }(),
                      const SizedBox(height: SnaparaSpace.md),
                      Wrap(
                        spacing: SnaparaSpace.xs + 2,
                        runSpacing: SnaparaSpace.xs + 2,
                        children: [
                          for (final range in ProgressRange.values)
                            _RangePill(
                              label: range.label,
                              selected: widget.progress.range == range,
                              onTap: () {
                                setState(() => _scrubIndex = null);
                                widget.progress.setRange(range);
                              },
                            ),
                          _RangePill(
                            label: s.weightPercentToggle,
                            selected: widget.progress.percentageMode,
                            onTap: widget.progress.togglePercentageMode,
                          ),
                        ],
                      ),
                      if (selectedRecord != null && summary != null) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        WeightTrendChart(
                          records: weights,
                          movingAverageGrams: summary.movingAverageGrams,
                          unit: weightUnit,
                          percentageMode: widget.progress.percentageMode,
                          selectedIndex: selectedIdx,
                          onSelectIndex: (idx) =>
                              setState(() => _scrubIndex = idx),
                        ),
                        const SizedBox(height: SnaparaSpace.md),
                        Wrap(
                          spacing: SnaparaSpace.lg,
                          runSpacing: SnaparaSpace.sm,
                          children: [
                            _StatItem(
                              label: s.summaryStartLabel,
                              value: UnitConverter.formatWeight(
                                summary.startGrams,
                                weightUnit,
                                locale: locale,
                              ),
                            ),
                            _StatItem(
                              label: s.summaryLatestLabel,
                              value: UnitConverter.formatWeight(
                                summary.latestGrams,
                                weightUnit,
                                locale: locale,
                              ),
                            ),
                            _StatItem(
                              label: s.summaryChangeLabel,
                              value: UnitConverter.formatWeightDelta(
                                summary.deltaGrams,
                                weightUnit,
                                locale: locale,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: SnaparaSpace.md),
                        Text(
                          s.weightAddSecondHint,
                          style: context.secondaryText,
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.md),
                      SnaparaAction(
                        label: s.weightAddAction,
                        icon: Icons.add_rounded,
                        onPressed: () async {
                          final changed = await showWeightEditorSheet(
                            context,
                            controller: widget.progress,
                            journeyId: activeJourney.id,
                            unit: weightUnit,
                            defaultDate: widget.today.selectedDate,
                          );
                          if (changed) {
                            setState(() => _scrubIndex = null);
                            widget.onSyncAll();
                          }
                        },
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(s.weightMedicalDisclaimer, style: context.metadata),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
            ],
            if (widget.capture case final captureController?) ...[
              InlinePoseCompareCard(
                capture: captureController,
                journeyStartDate: activeJourney.startedAt,
                onOpenCompare: () => context.push('/capture/compare'),
                onOpenCapture: () => context.go(SnaparaTab.smartCamera.path),
                onOpenImport: () => context.push('/capture/import'),
              ),
              const SizedBox(height: SnaparaSpace.lg),
            ],
            DecoratedBox(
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
                      title: SnaparaHeading(s.heightSectionTitle),
                      action: _UnitPill(
                        label: DomainLabels.lengthUnitName(lengthUnit),
                        onTap: _cycleLengthUnit,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final heightText = Text(
                          latestHeight == null
                              ? '--'
                              : UnitConverter.formatLength(
                                  latestHeight.valueMillimeters,
                                  lengthUnit,
                                  locale: locale,
                                ),
                          style: context.sectionTitle.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: context.metadata.fontFeatures,
                          ),
                        );
                        final logBtn = SnaparaAction(
                          label: latestHeight == null
                              ? s.heightLogAction
                              : s.journeyEditAction,
                          icon: latestHeight == null
                              ? Icons.add_rounded
                              : Icons.edit_outlined,
                          kind: SnaparaActionStyle.secondary,
                          onPressed: () async {
                            final changed = await showMeasurementEditorSheet(
                              context,
                              controller: widget.progress,
                              journeyId: activeJourney.id,
                              unit: lengthUnit,
                              defaultDate: widget.today.selectedDate,
                              initialMetricKey:
                                  MeasurementMetric.height.storageKey,
                              editing: latestHeight,
                            );
                            if (changed) widget.onSyncAll();
                          },
                        );
                        if (context.expandedText ||
                            constraints.maxWidth < 260) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              heightText,
                              const SizedBox(height: SnaparaSpace.sm),
                              logBtn,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: heightText),
                            const SizedBox(width: SnaparaSpace.sm),
                            logBtn,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            DecoratedBox(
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
                      title: SnaparaHeading(s.measurementsTitle),
                      action: SnaparaAction(
                        label: s.measurementAddAction,
                        icon: Icons.add_rounded,
                        kind: SnaparaActionStyle.plain,
                        onPressed: () async {
                          final changed = await showMeasurementEditorSheet(
                            context,
                            controller: widget.progress,
                            journeyId: activeJourney.id,
                            unit: lengthUnit,
                            defaultDate: widget.today.selectedDate,
                          );
                          if (changed) widget.onSyncAll();
                        },
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    if (nonHeightEntries.isEmpty)
                      Text(s.progressEmptyBody, style: context.secondaryText)
                    else
                      SnaparaGroup(
                        surface: false,
                        inset: 0,
                        rows: [
                          for (final entry in nonHeightEntries)
                            () {
                              final first = entry.value.first;
                              final latest = entry.value.last;
                              final delta =
                                  latest.valueMillimeters -
                                  first.valueMillimeters;
                              return SnaparaRow(
                                inset: 0,
                                icon: Icons.straighten_rounded,
                                title:
                                    '${DomainLabels.measurementMetric(s, entry.key)}: '
                                    '${UnitConverter.formatLength(latest.valueMillimeters, lengthUnit, locale: locale)}',
                                subtitle:
                                    '${s.summaryStartLabel}: ${UnitConverter.formatLength(first.valueMillimeters, lengthUnit, locale: locale)} · '
                                    '${s.summaryChangeLabel}: ${UnitConverter.formatLengthDelta(delta, lengthUnit, locale: locale)}',
                                onTap: () async {
                                  final changed =
                                      await showMeasurementEditorSheet(
                                        context,
                                        controller: widget.progress,
                                        journeyId: activeJourney.id,
                                        unit: lengthUnit,
                                        defaultDate: widget.today.selectedDate,
                                        editing: latest,
                                      );
                                  if (changed) widget.onSyncAll();
                                },
                              );
                            }(),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaGroup(
              rows: [
                SnaparaRow(
                  icon: Icons.compare_outlined,
                  title: s.showcaseComparePhotos,
                  onTap: () => context.push('/capture/compare'),
                ),
                SnaparaRow(
                  icon: Icons.photo_library_outlined,
                  title: s.showcaseLibrary,
                  onTap: () => context.push('/capture/archive'),
                ),
                SnaparaRow(
                  icon: Icons.camera_alt_outlined,
                  title: s.showcaseCapture,
                  onTap: () => context.go(SnaparaTab.smartCamera.path),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CompareHeaderPill extends StatelessWidget {
  const _CompareHeaderPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.palette.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: context.palette.outlineVariant.withValues(alpha: 0.7),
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
              vertical: SnaparaSpace.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: context.secondaryText.copyWith(
                    color: context.palette.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: context.palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _UnitPill extends StatelessWidget {
  const _UnitPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.palette.surfaceContainerHighest,
      borderRadius: SnaparaShape.control,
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
              horizontal: SnaparaSpace.sm + 2,
              vertical: SnaparaSpace.xs,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.metadata.copyWith(
                  color: context.palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RangePill extends StatelessWidget {
  const _RangePill({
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
        ? context.palette.primary
        : context.palette.surfaceContainerLowest;
    final foreground = selected
        ? context.palette.onPrimary
        : context.palette.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected
                ? context.palette.primary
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
                vertical: SnaparaSpace.xs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: context.metadata.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: context.metadata),
      const SizedBox(height: 2),
      Text(
        value,
        style: context.readingText.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: context.metadata.fontFeatures,
        ),
      ),
    ],
  );
}
