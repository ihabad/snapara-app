import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_camera_page.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/presentation/today_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../presentation/lifestyle_controller.dart';
import '../presentation/lifestyle_editors.dart';

class LifestyleTabView extends StatelessWidget {
  const LifestyleTabView({
    required this.journeys,
    required this.today,
    required this.lifestyle,
    required this.onSyncAll,
    this.isPro = false,
    this.preferences,
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final LifestyleController lifestyle;
  final VoidCallback onSyncAll;
  final bool isPro;
  final PreferencesController? preferences;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([journeys, lifestyle]),
      builder: (context, _) {
        final activeJourney = journeys.activeJourney;
        if (activeJourney == null) {
          return SnaparaState(
            kind: SnaparaStateKind.empty,
            title: s.startFirstJourneyTitle,
            message: s.startFirstJourneyBody,
            action: SnaparaAction(
              label: s.journeyStartAction,
              icon: Icons.add_rounded,
              onPressed: () async {
                await showJourneyEditorSheet(
                  context,
                  controller: journeys,
                  isPro: isPro,
                  preferences: preferences,
                );
                onSyncAll();
              },
            ),
          );
        }
        if (lifestyle.loading && lifestyle.dayData.isEmpty) {
          return SnaparaState(
            kind: SnaparaStateKind.loading,
            title: s.workspaceLoading,
          );
        }
        if (lifestyle.error != null) {
          return SnaparaState(
            kind: SnaparaStateKind.error,
            title: s.workspaceErrorTitle,
            message: s.workspaceErrorBody,
            action: SnaparaAction(
              label: s.labRetry,
              onPressed: lifestyle.error == StorageFailure.locked
                  ? onSyncAll
                  : () => lifestyle.load(journeyId: activeJourney.id),
            ),
          );
        }

        final day = lifestyle.selectedDate;
        final data = lifestyle.dayData;
        final timeFmt = DateFormat.Hm(locale);
        final sleepWeek = lifestyle.weeklySleep;
        final maxSleep = sleepWeek.fold<int>(
          60,
          (best, item) => item.totalMinutes > best ? item.totalMinutes : best,
        );

        final totalKcal = data.nutrition.fold<int>(
          0,
          (sum, e) => sum + (e.calories ?? 0),
        );
        final totalProteinG =
            data.nutrition.fold<int>(
              0,
              (sum, e) => sum + (e.proteinTenthsG ?? 0),
            ) ~/
            10;
        final totalSleepMin = data.sleep.fold<int>(
          0,
          (sum, e) => sum + e.durationMinutes,
        );
        final avgSleepScore = data.sleep.isEmpty
            ? 0.0
            : data.sleep.fold<int>(0, (sum, e) => sum + e.quality) /
                  data.sleep.length;
        final totalActivityMin = data.activities.fold<int>(
          0,
          (sum, e) => sum + e.durationMinutes,
        );
        final totalActivityKcal = data.activities.fold<int>(
          0,
          (sum, e) => sum + (e.calories ?? 0),
        );
        final completedHabits = data.habits
            .where((h) => h.completedToday >= h.targetPerDay)
            .length;
        final streakDays =
            sleepWeek.where((point) => point.totalMinutes > 0).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.xs,
              children: [
                Text(
                  DateFormat.MMMMEEEEd(locale).format(day),
                  style: context.metadata,
                ),
                const CaptureEncryptedPill(),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            SelectableWeekStrip(
              selectedDate: day,
              anchorToday: DateTime.now(),
              onSelected: (picked) {
                today.selectDate(picked, journeyId: activeJourney.id);
                lifestyle.load(journeyId: activeJourney.id, day: picked);
              },
            ),
            const SizedBox(height: SnaparaSpace.lg),

            // 1. Nutrition grouped card
            _LifestyleCategoryCard(
              icon: Icons.restaurant_rounded,
              title: s.showcaseNutrition,
              summary: data.nutrition.isEmpty
                  ? null
                  : (totalKcal > 0
                        ? s.lifestyleCaloriesTotal(totalKcal)
                        : '${data.nutrition.length}'),
              detailLine: [
                if (totalProteinG > 0)
                  s.lifestyleProteinGrams(totalProteinG.toString()),
                if (streakDays > 0) s.lifestyleStreakDays(streakDays),
              ].join(' · '),
              completed: data.nutrition.isNotEmpty,
              actionLabel: s.showcaseQuickLog,
              onAdd: () async {
                final changed = await showNutritionEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: activeJourney.id,
                  day: day,
                );
                if (changed) onSyncAll();
              },
              emptyHint: s.todayNoLogsForDay,
              rows: [
                for (final entry in data.nutrition)
                  SnaparaRow(
                    inset: 0,
                    icon: Icons.restaurant_rounded,
                    title:
                        entry.note ?? DomainLabels.mealSlot(s, entry.mealSlot),
                    subtitle: [
                      DomainLabels.mealSlot(s, entry.mealSlot),
                      if (entry.calories != null) '${entry.calories} kcal',
                      timeFmt.format(entry.loggedAt),
                    ].join(' · '),
                    onTap: () async {
                      final changed = await showNutritionEditorSheet(
                        context,
                        controller: lifestyle,
                        journeyId: activeJourney.id,
                        day: day,
                        editing: entry,
                      );
                      if (changed) onSyncAll();
                    },
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),

            // 2. Sleep grouped card
            _LifestyleCategoryCard(
              icon: Icons.bedtime_outlined,
              title: s.showcaseSleep,
              summary: data.sleep.isEmpty
                  ? null
                  : s.showcaseSleepDuration(
                      totalSleepMin ~/ 60,
                      totalSleepMin % 60,
                    ),
              detailLine: data.sleep.isEmpty
                  ? null
                  : s.lifestyleQualitySummary(avgSleepScore.toStringAsFixed(1)),
              completed: data.sleep.isNotEmpty,
              actionLabel: s.showcaseQuickLog,
              onAdd: () async {
                final changed = await showSleepEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: activeJourney.id,
                  day: day,
                );
                if (changed) onSyncAll();
              },
              emptyHint: s.todayNoLogsForDay,
              rows: [
                for (final entry in data.sleep)
                  SnaparaRow(
                    inset: 0,
                    icon: Icons.bedtime_outlined,
                    title: s.showcaseSleepDuration(
                      entry.durationMinutes ~/ 60,
                      entry.durationMinutes % 60,
                    ),
                    subtitle:
                        '${s.sleepQualityLabel}: ${entry.quality}/5${entry.note != null ? ' · ${entry.note}' : ''}',
                    onTap: () async {
                      final changed = await showSleepEditorSheet(
                        context,
                        controller: lifestyle,
                        journeyId: activeJourney.id,
                        day: day,
                        editing: entry,
                      );
                      if (changed) onSyncAll();
                    },
                  ),
              ],
              footer: sleepWeek.isEmpty
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: SnaparaSpace.md),
                      child: SnaparaChart(
                        label: s.showcaseSleepWeek,
                        points: [
                          for (final point in sleepWeek)
                            (
                              fraction: maxSleep == 0
                                  ? 0.0
                                  : point.totalMinutes / maxSleep,
                              day: DateFormat.E(locale).format(point.day),
                              value: s.showcaseSleepDuration(
                                point.totalMinutes ~/ 60,
                                point.totalMinutes % 60,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: SnaparaSpace.md),

            // 3. Activity grouped card
            _LifestyleCategoryCard(
              icon: Icons.directions_walk_rounded,
              title: s.showcaseActivity,
              summary: data.activities.isEmpty
                  ? null
                  : s.showcaseActivityDuration(totalActivityMin),
              detailLine: totalActivityKcal > 0
                  ? s.lifestyleCaloriesTotal(totalActivityKcal)
                  : null,
              completed: data.activities.isNotEmpty,
              actionLabel: s.showcaseQuickLog,
              onAdd: () async {
                final changed = await showActivityEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: activeJourney.id,
                  day: day,
                );
                if (changed) onSyncAll();
              },
              emptyHint: s.todayNoLogsForDay,
              rows: [
                for (final entry in data.activities)
                  SnaparaRow(
                    inset: 0,
                    icon: Icons.directions_walk_rounded,
                    title:
                        entry.note ??
                        DomainLabels.activityType(s, entry.activityType),
                    subtitle: [
                      DomainLabels.activityType(s, entry.activityType),
                      s.showcaseActivityDuration(entry.durationMinutes),
                      timeFmt.format(entry.loggedAt),
                    ].join(' · '),
                    onTap: () async {
                      final changed = await showActivityEditorSheet(
                        context,
                        controller: lifestyle,
                        journeyId: activeJourney.id,
                        day: day,
                        editing: entry,
                      );
                      if (changed) onSyncAll();
                    },
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),

            // 4. Habits grouped card
            _LifestyleCategoryCard(
              icon: Icons.check_circle_outline_rounded,
              title: s.showcaseHabits,
              summary: data.habits.isEmpty
                  ? null
                  : '$completedHabits / ${data.habits.length}',
              detailLine: data.habits.isEmpty
                  ? null
                  : s.lifestyleHabitsCompleted(
                      completedHabits,
                      data.habits.length,
                    ),
              completed:
                  data.habits.isNotEmpty &&
                  completedHabits == data.habits.length,
              actionLabel: s.habitAddAction,
              onAdd: () async {
                final changed = await showHabitCreatorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: activeJourney.id,
                );
                if (changed) onSyncAll();
              },
              emptyHint: s.todayNoLogsForDay,
              rows: [
                for (final habit in data.habits)
                  SnaparaRow(
                    inset: 0,
                    icon: habit.completedToday >= habit.targetPerDay
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    title: habit.title,
                    subtitle: '${habit.completedToday} / ${habit.targetPerDay}',
                    onTap: () async {
                      final next = habit.completedToday >= habit.targetPerDay
                          ? 0
                          : habit.completedToday + 1;
                      final changed = await lifestyle.setHabitCount(
                        habitId: habit.id,
                        completedCount: next,
                      );
                      if (changed) onSyncAll();
                    },
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaStatus(
              s.weightMedicalDisclaimer,
              icon: Icons.info_outline_rounded,
            ),
            const SizedBox(height: SnaparaSpace.xs),
            SnaparaStatus(
              s.showcaseLifestyleOptional,
              icon: Icons.lock_outline_rounded,
            ),
          ],
        );
      },
    );
  }
}

class _LifestyleCategoryCard extends StatelessWidget {
  const _LifestyleCategoryCard({
    required this.icon,
    required this.title,
    required this.completed,
    required this.actionLabel,
    required this.onAdd,
    required this.emptyHint,
    required this.rows,
    this.summary,
    this.detailLine,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String? summary;
  final String? detailLine;
  final bool completed;
  final String actionLabel;
  final VoidCallback onAdd;
  final String emptyHint;
  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final headerTitle = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          completed ? Icons.check_circle_rounded : icon,
          size: 20,
          color: completed
              ? context.accentInk
              : context.palette.onSurfaceVariant,
        ),
        const SizedBox(width: SnaparaSpace.sm),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SnaparaHeading(title),
              if (summary case final text?) ...[
                const SizedBox(height: 2),
                Text(
                  text,
                  style: context.metadata.copyWith(color: context.accentInk),
                ),
              ],
              if (detailLine != null && detailLine!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  detailLine!,
                  style: context.metadata.copyWith(
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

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
              title: headerTitle,
              action: Material(
                color: context.palette.primary,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onAdd,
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
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: context.palette.onPrimary,
                            applyTextScaling: false,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              actionLabel,
                              overflow: TextOverflow.ellipsis,
                              style: context.metadata.copyWith(
                                color: context.palette.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (rows.isEmpty)
              Text(emptyHint, style: context.secondaryText)
            else
              SnaparaGroup(surface: false, inset: 0, rows: rows),
            ?footer,
          ],
        ),
      ),
    );
  }
}
