import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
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
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final ProgressController progress;
  final PreferencesController preferences;
  final VoidCallback onSyncAll;

  @override
  State<ProgressTabView> createState() => _ProgressTabViewState();
}

class _ProgressTabViewState extends State<ProgressTabView> {
  int? _scrubIndex;

  void _cycleWeightUnit() {
    const order = WeightUnit.values;
    final next = order[(order.indexOf(widget.preferences.weightUnit) + 1) % order.length];
    widget.preferences.setWeightUnit(next);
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
          final items = widget.progress.allWeights.reversed.toList(growable: false);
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
      ]),
      builder: (context, _) {
        final activeJourney = widget.journeys.activeJourney;
        if (activeJourney == null) {
          return SnaparaState(
            kind: SnaparaStateKind.empty,
            title: s.startFirstJourneyTitle,
            message: s.startFirstJourneyBody,
          );
        }
        if (widget.progress.loading &&
            widget.progress.allWeights.isEmpty &&
            widget.progress.allMeasurements.isEmpty) {
          return SnaparaState(
            kind: SnaparaStateKind.loading,
            title: s.workspaceLoading,
          );
        }
        if (widget.progress.error != null) {
          return SnaparaState(
            kind: SnaparaStateKind.error,
            title: s.workspaceErrorTitle,
            message: s.workspaceErrorBody,
            action: SnaparaAction(
              label: s.labRetry,
              onPressed: () => widget.progress.load(journeyId: activeJourney.id),
            ),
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.preferences.hideWeightTracking) ...[
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SnaparaHeading(s.weightSectionTitle),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(s.weightHiddenNotice, style: context.secondaryText),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),
            ] else ...[
              Row(
                children: [
                  Expanded(child: SnaparaHeading(s.weightSectionTitle)),
                  if (widget.progress.allWeights.isNotEmpty)
                    SnaparaIconButton(
                      label: s.weightHistoryButton,
                      icon: Icons.list_alt_rounded,
                      onPressed: () =>
                          _openWeightHistorySheet(context, activeJourney.id),
                    ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (selectedRecord != null && summary != null) ...[
                      ResponsiveSectionHeader(
                        title: Text(
                          widget.progress.percentageMode
                              ? '${((selectedRecord.weightGrams - summary.startGrams) / summary.startGrams * 100.0) >= 0 ? '+' : ''}${((selectedRecord.weightGrams - summary.startGrams) / summary.startGrams * 100.0).toStringAsFixed(1)}%'
                              : UnitConverter.formatWeight(
                                  selectedRecord.weightGrams,
                                  weightUnit,
                                  locale: locale,
                                ),
                          style: context.pageTitle.copyWith(
                            fontFeatures: context.metadata.fontFeatures,
                          ),
                        ),
                        action: SnaparaAction(
                          label: DomainLabels.weightUnitName(weightUnit),
                          kind: SnaparaActionStyle.secondary,
                          onPressed: _cycleWeightUnit,
                        ),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      WeightTrendChart(
                        records: weights,
                        movingAverageGrams: summary.movingAverageGrams,
                        unit: weightUnit,
                        percentageMode: widget.progress.percentageMode,
                        selectedIndex: selectedIdx,
                        onSelectIndex: (idx) => setState(() => _scrubIndex = idx),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Wrap(
                        spacing: SnaparaSpace.xs,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          for (final range in ProgressRange.values)
                            SnaparaAction(
                              label: range.label,
                              kind: widget.progress.range == range
                                  ? SnaparaActionStyle.primary
                                  : SnaparaActionStyle.secondary,
                              onPressed: () {
                                setState(() => _scrubIndex = null);
                                widget.progress.setRange(range);
                              },
                            ),
                          SnaparaAction(
                            label: s.weightPercentToggle,
                            kind: widget.progress.percentageMode
                                ? SnaparaActionStyle.primary
                                : SnaparaActionStyle.secondary,
                            onPressed: widget.progress.togglePercentageMode,
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.lg),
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
                    ] else
                      Text(s.weightAddSecondHint, style: context.secondaryText),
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
                    SnaparaStatus(
                      s.weightMedicalDisclaimer,
                      icon: Icons.info_outline_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),
            ],

            // Measurements section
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
            if (byMetric.isEmpty)
              SnaparaSurface(
                child: Text(s.progressEmptyBody, style: context.secondaryText),
              )
            else
              SnaparaGroup(
                rows: [
                  for (final entry in byMetric.entries)
                    () {
                      final first = entry.value.first;
                      final latest = entry.value.last;
                      final delta =
                          latest.valueMillimeters - first.valueMillimeters;
                      return SnaparaRow(
                        icon: Icons.straighten_rounded,
                        title:
                            '${DomainLabels.measurementMetric(s, entry.key)}: '
                            '${UnitConverter.formatLength(latest.valueMillimeters, lengthUnit, locale: locale)}',
                        subtitle:
                            '${s.summaryStartLabel}: ${UnitConverter.formatLength(first.valueMillimeters, lengthUnit, locale: locale)} · '
                            '${s.summaryChangeLabel}: ${UnitConverter.formatLengthDelta(delta, lengthUnit, locale: locale)}',
                        onTap: () async {
                          final changed = await showMeasurementEditorSheet(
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

            const SizedBox(height: SnaparaSpace.xl),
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
                  onTap: () => context.go(SnaparaTab.capture.path),
                ),
              ],
            ),
          ],
        );
      },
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
