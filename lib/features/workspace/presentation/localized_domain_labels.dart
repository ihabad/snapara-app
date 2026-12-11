import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/domain/journey.dart';
import '../../lifestyle/domain/lifestyle_entry.dart';
import '../../progress/domain/progress_records.dart';
import '../../settings/domain/app_preferences.dart';
import '../../timeline/domain/timeline_event.dart';

abstract final class DomainLabels {
  static String goalType(AppLocalizations s, JourneyGoalType goal) =>
      switch (goal) {
        JourneyGoalType.fitness => s.goalFitness,
        JourneyGoalType.wellness => s.goalWellness,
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
    return Semantics(
      button: true,
      selected: selected,
      label: fullLabel,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? context.palette.surfaceContainerHigh
            : Colors.transparent,
        borderRadius: SnaparaShape.control,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat.E(locale).format(date),
                    style: context.metadata.copyWith(
                      color: selected
                          ? context.palette.primary
                          : context.palette.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat.d(locale).format(date),
                    style: context.readingText.copyWith(
                      color: selected
                          ? context.palette.onSurface
                          : context.palette.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      fontFeatures: context.metadata.fontFeatures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
