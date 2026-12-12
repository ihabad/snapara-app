import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/domain/capture_media.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/domain/journey.dart';
import '../../lifestyle/domain/lifestyle_entry.dart';
import '../../progress/domain/progress_records.dart';
import '../../settings/domain/app_preferences.dart';
import '../../timeline/domain/timeline_event.dart';

abstract final class DomainLabels {
  static String goalType(AppLocalizations s, JourneyGoalType goal) =>
      switch (goal) {
        JourneyGoalType.strength => s.goalStrength,
        JourneyGoalType.endurance => s.goalEndurance,
        JourneyGoalType.wellness => s.goalWellness,
        JourneyGoalType.fitness => s.goalFitness,
        JourneyGoalType.recovery => s.goalRecovery,
        JourneyGoalType.custom => s.goalCustom,
      };

  static String mealSlot(AppLocalizations s, MealSlot slot) => switch (slot) {
    MealSlot.breakfast => s.mealBreakfast,
    MealSlot.lunch => s.mealLunch,
    MealSlot.dinner => s.mealDinner,
    MealSlot.snack => s.mealSnack,
    MealSlot.other => s.mealOther,
  };

  static String activityType(AppLocalizations s, ActivityKind kind) =>
      switch (kind) {
        ActivityKind.walk => s.activityWalk,
        ActivityKind.run => s.activityRun,
        ActivityKind.strength => s.activityStrength,
        ActivityKind.mobility => s.activityMobility,
        ActivityKind.cycling => s.activityCycling,
        ActivityKind.other => s.mealOther,
      };

  static String measurementMetric(AppLocalizations s, String key) =>
      switch (MeasurementMetric.tryFromKey(key)) {
        MeasurementMetric.height => s.measurementMetricHeight,
        MeasurementMetric.waist => s.metricWaist,
        MeasurementMetric.chest => s.metricChest,
        MeasurementMetric.hips => s.metricHips,
        MeasurementMetric.shoulders => s.metricShoulders,
        MeasurementMetric.upperArmLeft => s.metricUpperArmLeft,
        MeasurementMetric.upperArmRight => s.metricUpperArmRight,
        MeasurementMetric.forearmLeft => s.metricForearmLeft,
        MeasurementMetric.forearmRight => s.metricForearmRight,
        MeasurementMetric.thighLeft => s.metricThighLeft,
        MeasurementMetric.thighRight => s.metricThighRight,
        MeasurementMetric.calfLeft => s.metricCalfLeft,
        MeasurementMetric.calfRight => s.metricCalfRight,
        MeasurementMetric.neck => s.metricNeck,
        null =>
          key.startsWith('custom:') ? key.substring('custom:'.length) : key,
      };

  static IconData timelineIcon(TimelineEventType type) => switch (type) {
    TimelineEventType.journeyStarted => Icons.flag_outlined,
    TimelineEventType.photo => Icons.camera_alt_outlined,
    TimelineEventType.nutrition => Icons.restaurant_rounded,
    TimelineEventType.sleep => Icons.bedtime_outlined,
    TimelineEventType.activity => Icons.directions_walk_rounded,
    TimelineEventType.habit => Icons.check_circle_outline_rounded,
    TimelineEventType.weight => Icons.monitor_weight_outlined,
    TimelineEventType.measurement => Icons.straighten_rounded,
  };

  static String timelineTitle(AppLocalizations s, TimelineEvent event) =>
      switch (event.type) {
        TimelineEventType.journeyStarted => s.timelineJourneyStarted,
        TimelineEventType.photo => s.showcaseFrontPhoto,
        TimelineEventType.nutrition => s.showcaseNutrition,
        TimelineEventType.sleep => s.showcaseSleep,
        TimelineEventType.activity => s.showcaseActivity,
        TimelineEventType.habit => s.showcaseHabits,
        TimelineEventType.weight => s.weightSectionTitle,
        TimelineEventType.measurement => s.measurementsTitle,
      };

  static String weightUnitName(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
    WeightUnit.stLb => 'st · lb',
    WeightUnit.lbOz => 'lb · oz',
  };

  static String lengthUnitName(LengthUnit unit) => switch (unit) {
    LengthUnit.cm => 'cm',
    LengthUnit.inch => 'in',
    LengthUnit.ftIn => 'ft · in',
  };

  static String capturePose(AppLocalizations s, CapturePose pose) =>
      switch (pose) {
        CapturePose.front => s.showcaseFront,
        CapturePose.left => s.showcaseLeft,
        CapturePose.right => s.showcaseRight,
        CapturePose.back => s.showcaseBackPose,
      };
}

class VaultPhotoThumbnail extends StatefulWidget {
  const VaultPhotoThumbnail({
    required this.capture,
    required this.controller,
    required this.semanticLabel,
    this.fit = BoxFit.cover,
    super.key,
  });

  final CapturedPhoto capture;
  final ProductionCaptureController controller;
  final String semanticLabel;
  final BoxFit fit;

  @override
  State<VaultPhotoThumbnail> createState() => _VaultPhotoThumbnailState();
}

class _VaultPhotoThumbnailState extends State<VaultPhotoThumbnail> {
  @override
  void initState() {
    super.initState();
    _triggerLoad();
  }

  @override
  void didUpdateWidget(covariant VaultPhotoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.capture.id != widget.capture.id) {
      _triggerLoad();
    }
  }

  void _triggerLoad() {
    if (widget.controller.cachedThumbnail(widget.capture.id) == null) {
      unawaited(widget.controller.ensureThumbnail(widget.capture.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final bytes = widget.controller.cachedThumbnail(widget.capture.id);
        if (bytes == null) {
          return ColoredBox(
            color: context.palette.surfaceContainer,
            child: SnaparaState(
              kind: SnaparaStateKind.loading,
              title: s.showcaseLoadingPhoto,
              compact: true,
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final dpr = MediaQuery.devicePixelRatioOf(context);
            final logicalWidth = constraints.hasBoundedWidth && constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final targetCacheWidth = (logicalWidth * dpr).round().clamp(128, 1024);
            return Image.memory(
              bytes,
              fit: widget.fit,
              width: double.infinity,
              height: double.infinity,
              cacheWidth: targetCacheWidth,
              semanticLabel: widget.semanticLabel,
              errorBuilder: (context, _, _) => ColoredBox(
                color: context.palette.surfaceContainer,
                child: SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.showcasePhotoUnavailable,
                  compact: true,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class ResponsiveSectionHeader extends StatelessWidget {
  const ResponsiveSectionHeader({
    required this.title,
    required this.action,
    super.key,
  });

  final Widget title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    if (context.expandedText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: SnaparaSpace.xs),
          action,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: title),
        action,
      ],
    );
  }
}

/// Shared selectable 7-day strip that collapses into an accessible sheet button
/// when text scaling reaches expanded accessibility thresholds.
class SelectableWeekStrip extends StatelessWidget {
  const SelectableWeekStrip({
    required this.selectedDate,
    required this.anchorToday,
    required this.onSelected,
    super.key,
  });

  final DateTime selectedDate;
  final DateTime anchorToday;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateTime(anchorToday.year, anchorToday.month, anchorToday.day);
    final dates = [
      for (var offset = 6; offset >= 0; offset--)
        today.subtract(Duration(days: offset)),
    ];
    final current = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    void openSheet() {
      showSnaparaSheet<void>(
        context,
        title: s.showcaseWeeklyDates,
        closeLabel: s.showcaseClose,
        builder: (sheetContext) => SnaparaGroup(
          surface: false,
          rows: [
            for (final date in dates)
              Semantics(
                selected: date == current,
                child: SnaparaRow(
                  icon: date == current
                      ? Icons.check_rounded
                      : Icons.today_rounded,
                  title: DateFormat.MMMMEEEEd(locale).format(date),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onSelected(date);
                  },
                ),
              ),
          ],
        ),
      );
    }

    if (context.expandedText) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: SnaparaAction(
          label: s.showcaseWeek,
          icon: Icons.calendar_view_week_rounded,
          kind: SnaparaActionStyle.secondary,
          onPressed: openSheet,
        ),
      );
    }

    return Row(
      children: [
        for (final date in dates)
          Expanded(
            child: _DayChip(
              date: date,
              selected: date == current,
              locale: locale,
              onTap: () => onSelected(date),
            ),
          ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.date,
    required this.selected,
    required this.locale,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fullLabel = DateFormat.MMMMEEEEd(locale).format(date);
    final background = selected
        ? context.palette.primary
        : context.palette.surfaceContainerLow;
    final dayColor = selected
        ? context.palette.onPrimary
        : context.palette.onSurfaceVariant;
    final dateColor = selected
        ? context.palette.onPrimary
        : context.palette.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: fullLabel,
        excludeSemantics: true,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: SnaparaShape.control,
            side: BorderSide(
              color: selected
                  ? context.palette.primary
                  : context.palette.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat.E(locale).format(date),
                      style: context.metadata.copyWith(
                        color: dayColor,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat.d(locale).format(date),
                      style: context.readingText.copyWith(
                        color: dateColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: context.metadata.fontFeatures,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
