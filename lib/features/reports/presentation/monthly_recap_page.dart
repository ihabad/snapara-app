import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../progress/domain/unit_converter.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../domain/studio_models.dart';
import 'reports_controller.dart';

/// Screen 38 — Monthly Recap.
/// Displays factual monthly milestones, encrypted on-device check-in photos,
/// and strictly user-initiated viewing/sharing controls (zero auto-publishing).
class MonthlyRecapPage extends StatefulWidget {
  const MonthlyRecapPage({
    required this.journeys,
    required this.capture,
    required this.reports,
    required this.preferences,
    required this.isPro,
    super.key,
  });

  final JourneyController journeys;
  final ProductionCaptureController capture;
  final ReportsController reports;
  final PreferencesController preferences;
  final bool isPro;

  @override
  State<MonthlyRecapPage> createState() => _MonthlyRecapPageState();
}

class _MonthlyRecapPageState extends State<MonthlyRecapPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  StudioRangeSummary? _recap;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadMonth());
  }

  DateTime get _currentMonth =>
      DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _loadMonth() async {
    final activeJourney = widget.journeys.activeJourney;
    if (activeJourney == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    final summary = await widget.reports.queryMonthRecap(
      journeyId: activeJourney.id,
      year: _month.year,
      month: _month.month,
      includeWeight: !widget.preferences.hideWeightTracking,
    );
    if (!mounted) return;
    if (summary != null) {
      for (final photo in summary.photos.take(6)) {
        unawaited(widget.capture.ensureThumbnail(photo.id));
      }
    }
    setState(() {
      _recap = summary;
      _loading = false;
    });
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isAfter(_currentMonth)) return;
    setState(() => _month = next);
    unawaited(_loadMonth());
  }

  Future<void> _exportRecapShareCard(StudioRangeSummary recap) async {
    if (_exporting || recap.photos.length < 2) return;
    setState(() => _exporting = true);
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final before = recap.photos.first;
    final after = recap.photos.last;
    final hideDates = widget.reports.privacy.hideDates;
    final artifact = await widget.reports.exportShareCard(
      isPro: widget.isPro,
      title: DateFormat.yMMMM(locale).format(_month),
      beforePhotoId: before.id,
      afterPhotoId: after.id,
      beforeLabel: hideDates
          ? s.journeyDayOpenEnded(recap.journey.dayNumberOn(before.takenAt))
          : DateFormat.MMMd(locale).format(before.takenAt.toLocal()),
      afterLabel: hideDates
          ? s.journeyDayOpenEnded(recap.journey.dayNumberOn(after.takenAt))
          : DateFormat.MMMd(locale).format(after.takenAt.toLocal()),
      summaryLine: s.journeyStatsDaysAndPhotos(
        recap.activeDays,
        recap.photos.length,
      ),
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    if (artifact != null) {
      await showSnaparaSheet<void>(
        context,
        title: s.reportsMonthlyRecapSafeShare,
        closeLabel: s.showcaseClose,
        builder: (sheetCtx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SnaparaStatus(
              '${(artifact.byteCount / 1024).toStringAsFixed(1)} KB · ${artifact.mimeType}',
              icon: Icons.check_circle_outline_rounded,
            ),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: s.studioShareExport,
              icon: Icons.ios_share_rounded,
              onPressed: () async {
                Navigator.pop(sheetCtx);
                await widget.reports.shareArtifact(artifact);
              },
            ),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.studioSaveToDevice,
              icon: Icons.save_alt_rounded,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: () async {
                Navigator.pop(sheetCtx);
                await widget.reports.saveArtifactToDevice(
                  artifact,
                  suggestedFileName:
                      'snapara_recap_${_month.year}_${_month.month}.png',
                );
              },
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final palette = context.palette;
    final monthTitle = DateFormat.yMMMM(locale).format(_month);
    final canGoNext = _month.isBefore(_currentMonth);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.capture, widget.preferences]),
      builder: (context, _) {
        final recap = _recap;
        final hideWeight = widget.preferences.hideWeightTracking;
        final weightSummary = (recap == null || hideWeight)
            ? null
            : UnitConverter.summarizeWeightHistory(recap.weights);

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: SnaparaIconButton(
                    label: s.showcaseBack,
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/reports');
                      }
                    },
                  ),
                  title: s.reportsMonthlyRecapTitle,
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
              const SizedBox(height: SnaparaSpace.sm),
              // Month Switcher
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.card,
                  border: Border.all(color: context.hairlineColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.sm,
                    vertical: SnaparaSpace.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: s.showcaseBack,
                        onPressed: () => _shiftMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Text(
                          monthTitle,
                          textAlign: TextAlign.center,
                          style: context.sectionTitle,
                        ),
                      ),
                      IconButton(
                        tooltip: monthTitle,
                        onPressed: canGoNext ? () => _shiftMonth(1) : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Explicit Actual Data + Private On-Device Banner
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainer,
                  borderRadius: SnaparaShape.control,
                  border: Border.all(color: context.hairlineColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: context.accentInk,
                      ),
                      const SizedBox(width: SnaparaSpace.sm),
                      Expanded(
                        child: Text(
                          s.reportsMonthlyRecapPrivateNotice,
                          style: context.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),

              if (_loading)
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                )
              else if (recap == null || !recap.hasAnyRecordedData)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.reportsEmptyPeriodTitle,
                  message: s.reportsEmptyPeriodBody,
                )
              else ...[
                Text(
                  s.reportsMonthlyRecapMilestones,
                  style: context.sectionTitle,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Wrap(
                  spacing: SnaparaSpace.sm,
                  runSpacing: SnaparaSpace.sm,
                  children: [
                    _RecapMilestoneChip(
                      label: s.reportsMetricProgress,
                      value: s.journeyStatsDaysAndPhotos(
                        recap.activeDays,
                        recap.photos.length,
                      ),
                    ),
                    _RecapMilestoneChip(
                      label: s.reportsMetricWeight,
                      value: hideWeight
                          ? s.reportsWeightHiddenLabel
                          : (weightSummary == null
                                ? s.reportsNoDataLabel
                                : UnitConverter.formatWeightDelta(
                                    weightSummary.deltaGrams,
                                    widget.preferences.weightUnit,
                                    locale: locale,
                                  )),
                    ),
                    _RecapMilestoneChip(
                      label: s.reportsMetricNutrition,
                      value: recap.nutritionCount == 0
                          ? s.reportsNoDataLabel
                          : s.reportsCountLogged(recap.nutritionCount),
                    ),
                    _RecapMilestoneChip(
                      label: s.reportsMetricExercise,
                      value: recap.activityCount == 0
                          ? s.reportsNoDataLabel
                          : (recap.recordedActivityMinutesTotal != null
                                ? '${recap.recordedActivityMinutesTotal} min'
                                : s.reportsCountLogged(recap.activityCount)),
                    ),
                    _RecapMilestoneChip(
                      label: s.reportsMetricSleep,
                      value: recap.sleepCount == 0
                          ? s.reportsNoDataLabel
                          : s.reportsCountLogged(recap.sleepCount),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.xl),

                Text(s.reportsMonthlyRecapPhotos, style: context.sectionTitle),
                const SizedBox(height: SnaparaSpace.sm),
                if (recap.photos.isEmpty)
                  Text(
                    s.reportsMonthlyRecapNoPhotos,
                    style: context.secondaryText,
                  )
                else
                  Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      for (final photo in recap.photos.take(6))
                        SizedBox(
                          width: 96,
                          height: 124,
                          child: ClipRRect(
                            borderRadius: SnaparaShape.control,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: palette.surfaceContainerHigh,
                              ),
                              child: widget.capture.cachedThumbnail(photo.id) !=
                                      null
                                  ? Image.memory(
                                      widget.capture.cachedThumbnail(photo.id)!,
                                      fit: BoxFit.cover,
                                    )
                                  : const Center(
                                      child: Icon(Icons.photo_outlined),
                                    ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: SnaparaSpace.xl),

                Text(
                  s.reportsMonthlyRecapSafeShare,
                  style: context.sectionTitle,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaAction(
                  label: s.reportsGenerateShareCardButton,
                  icon: Icons.ios_share_rounded,
                  onPressed: _exporting || recap.photos.length < 2
                      ? null
                      : () => _exportRecapShareCard(recap),
                ),
                if (recap.photos.length < 2) ...[
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(
                    s.studioNeedTwoPhotosBody,
                    style: context.metadata.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.md),
                Text(
                  s.reportsSimulationSeparationNote,
                  style: context.metadata.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _RecapMilestoneChip extends StatelessWidget {
  const _RecapMilestoneChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.control,
        border: Border.all(color: context.hairlineColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaSpace.md,
          vertical: SnaparaSpace.sm + 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: context.metadata.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: context.cardTitle.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.pureWhite
                    : palette.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
