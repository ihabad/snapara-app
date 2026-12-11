import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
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
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final LifestyleController lifestyle;
  final VoidCallback onSyncAll;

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
              onPressed: () => lifestyle.load(journeyId: activeJourney.id),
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              DateFormat.MMMMEEEEd(locale).format(day),
              style: context.metadata,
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
            const SizedBox(height: SnaparaSpace.xl),

            // Nutrition section
            _SectionHeader(
              title: s.showcaseNutrition,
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
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (data.nutrition.isNotEmpty)
              SnaparaGroup(
                rows: [
                  for (final entry in data.nutrition)
                    SnaparaRow(
                      icon: Icons.restaurant_rounded,
                      title:
                          entry.note ??
                          DomainLabels.mealSlot(s, entry.mealSlot),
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
            const SizedBox(height: SnaparaSpace.lg),

            // Sleep section
            _SectionHeader(
              title: s.showcaseSleep,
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
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (data.sleep.isNotEmpty)
              SnaparaGroup(
                rows: [
                  for (final entry in data.sleep)
                    SnaparaRow(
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
              ),
            const SizedBox(height: SnaparaSpace.lg),

            // Activity section
            _SectionHeader(
              title: s.showcaseActivity,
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
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (data.activities.isNotEmpty)
              SnaparaGroup(
                rows: [
                  for (final entry in data.activities)
                    SnaparaRow(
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
            const SizedBox(height: SnaparaSpace.lg),

            // Habits section
            _SectionHeader(
              title: s.showcaseHabits,
              actionLabel: s.habitAddAction,
              onAdd: () async {
                final changed = await showHabitCreatorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: activeJourney.id,
                );
                if (changed) onSyncAll();
              },
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (data.habits.isNotEmpty)
              SnaparaGroup(
                rows: [
                  for (final habit in data.habits)
                    SnaparaRow(
                      icon: habit.completedToday >= habit.targetPerDay
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      title: habit.title,
                      subtitle:
                          '${habit.completedToday} / ${habit.targetPerDay}',
                      onTap: () async {
                        final next =
                            habit.completedToday >= habit.targetPerDay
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

            if (sleepWeek.isNotEmpty) ...[
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaChart(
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
            ],
            const SizedBox(height: SnaparaSpace.lg),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAdd,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ResponsiveSectionHeader(
    title: SnaparaHeading(title),
    action: SnaparaAction(
      label: actionLabel,
      icon: Icons.add_rounded,
      kind: SnaparaActionStyle.plain,
      onPressed: onAdd,
    ),
  );
}
