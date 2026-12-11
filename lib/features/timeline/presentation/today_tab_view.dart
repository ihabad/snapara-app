import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/domain/journey.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../lifestyle/presentation/lifestyle_editors.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_editors.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/timeline_event.dart';
import '../presentation/today_controller.dart';

class TodayTabView extends StatelessWidget {
  const TodayTabView({
    required this.journeys,
    required this.today,
    required this.lifestyle,
    required this.progress,
    required this.preferences,
    required this.isPro,
    required this.onSyncAll,
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final LifestyleController lifestyle;
  final ProgressController progress;
  final PreferencesController preferences;
  final bool isPro;
  final VoidCallback onSyncAll;

  Future<void> _openQuickLog(BuildContext context, Journey journey) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.showcaseQuickLog,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => ListenableBuilder(
        listenable: preferences,
        builder: (innerContext, _) => SnaparaGroup(
          surface: false,
          rows: [
            SnaparaRow(
              icon: Icons.restaurant_rounded,
              title: s.showcaseNutrition,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final changed = await showNutritionEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: journey.id,
                  day: today.selectedDate,
                );
                if (changed) onSyncAll();
              },
            ),
            SnaparaRow(
              icon: Icons.bedtime_outlined,
              title: s.showcaseSleep,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final changed = await showSleepEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: journey.id,
                  day: today.selectedDate,
                );
                if (changed) onSyncAll();
              },
            ),
            SnaparaRow(
              icon: Icons.directions_walk_rounded,
              title: s.showcaseActivity,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final changed = await showActivityEditorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: journey.id,
                  day: today.selectedDate,
                );
                if (changed) onSyncAll();
              },
            ),
            SnaparaRow(
              icon: Icons.check_circle_outline_rounded,
              title: s.showcaseHabits,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final changed = await showHabitCreatorSheet(
                  context,
                  controller: lifestyle,
                  journeyId: journey.id,
                );
                if (changed) onSyncAll();
              },
            ),
            if (!preferences.hideWeightTracking)
              SnaparaRow(
                icon: Icons.monitor_weight_outlined,
                title: s.weightAddAction,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  if (!context.mounted) return;
                  final changed = await showWeightEditorSheet(
                    context,
                    controller: progress,
                    journeyId: journey.id,
                    unit: preferences.weightUnit,
                    defaultDate: today.selectedDate,
                  );
                  if (changed) onSyncAll();
                },
              ),
            SnaparaRow(
              icon: Icons.straighten_rounded,
              title: s.measurementAddAction,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final changed = await showMeasurementEditorSheet(
                  context,
                  controller: progress,
                  journeyId: journey.id,
                  unit: preferences.lengthUnit,
                  defaultDate: today.selectedDate,
                );
                if (changed) onSyncAll();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([journeys, today, preferences]),
      builder: (context, _) {
        if ((journeys.loading || today.loading) && today.summary == null) {
          return SnaparaState(
            kind: SnaparaStateKind.loading,
            title: s.workspaceLoading,
          );
        }
        if (journeys.error != null && journeys.allJourneys.isEmpty) {
          return SnaparaState(
            kind: SnaparaStateKind.error,
            title: s.workspaceErrorTitle,
            message: s.workspaceErrorBody,
            action: SnaparaAction(
              label: s.labRetry,
              onPressed: journeys.load,
            ),
          );
        }

        final activeJourney = journeys.activeJourney;
        if (activeJourney == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.startFirstJourneyTitle,
                message: s.startFirstJourneyBody,
                action: SnaparaAction(
                  label: s.journeyCreateAction,
                  icon: Icons.add_rounded,
                  onPressed: () async {
                    await showJourneyEditorSheet(
                      context,
                      controller: journeys,
                      isPro: isPro,
                    );
                    onSyncAll();
                  },
                ),
              ),
              if (journeys.archivedJourneys.isNotEmpty) ...[
                const SizedBox(height: SnaparaSpace.md),
                SnaparaAction(
                  label: s.journeysManageTitle,
                  icon: Icons.inventory_2_outlined,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () async {
                    await showJourneyManagerSheet(
                      context,
                      controller: journeys,
                      isPro: isPro,
                    );
                    onSyncAll();
                  },
                ),
              ],
            ],
          );
        }

        final selectedDate = today.selectedDate;
        final summary = today.summary;
        final dayCount = activeJourney.dayNumberOn(selectedDate);
        final durationLabel = activeJourney.durationDays == null
            ? s.journeyDayOpenEnded(dayCount)
            : s.journeyDayCount(dayCount, activeJourney.durationDays!);
        final statsLabel = s.journeyStatsDaysAndPhotos(
          summary?.activeDays ?? 0,
          summary?.photoCount ?? 0,
        );
        final events = summary?.events ?? const <TimelineEvent>[];
        final timeFmt = DateFormat.Hm(locale);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              DateFormat.MMMMEEEEd(locale).format(selectedDate),
              style: context.metadata,
            ),
            const SizedBox(height: SnaparaSpace.md),
            SelectableWeekStrip(
              selectedDate: selectedDate,
              anchorToday: DateTime.now(),
              onSelected: (day) {
                today.selectDate(day, journeyId: activeJourney.id);
                lifestyle.load(journeyId: activeJourney.id, day: day);
              },
            ),
            const SizedBox(height: SnaparaSpace.xl),
            SnaparaSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activeJourney.title,
                          style: context.sectionTitle,
                        ),
                      ),
                      SnaparaIconButton(
                        label: s.journeysManageTitle,
                        icon: Icons.tune_rounded,
                        onPressed: () async {
                          await showJourneyManagerSheet(
                            context,
                            controller: journeys,
                            isPro: isPro,
                          );
                          onSyncAll();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(
                    '$durationLabel · ${DomainLabels.goalType(s, activeJourney.goalType)}',
                    style: context.readingText.copyWith(
                      fontFeatures: context.metadata.fontFeatures,
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(statsLabel, style: context.secondaryText),
                ],
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                SnaparaAction(
                  label: s.showcaseCapture,
                  icon: Icons.camera_alt_outlined,
                  onPressed: () => context.go(SnaparaTab.capture.path),
                ),
                SnaparaAction(
                  label: s.showcaseQuickLog,
                  icon: Icons.add_rounded,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () => _openQuickLog(context, activeJourney),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.xl),
            SnaparaHeading(s.showcaseTimeline),
            const SizedBox(height: SnaparaSpace.sm),
            if (events.isEmpty)
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.todayNoLogsForDay,
                action: SnaparaAction(
                  label: s.showcaseQuickLog,
                  icon: Icons.add_rounded,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () => _openQuickLog(context, activeJourney),
                ),
              )
            else
              SnaparaGroup(
                rows: [
                  for (final event in events)
                    SnaparaRow(
                      icon: DomainLabels.timelineIcon(event.type),
                      title: event.summary ?? DomainLabels.timelineTitle(s, event),
                      subtitle:
                          '${DomainLabels.timelineTitle(s, event)} · ${timeFmt.format(event.occurredAt)}',
                    ),
                ],
              ),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaStatus(
              s.privacyGuaranteeBody,
              icon: Icons.lock_outline_rounded,
            ),
          ],
        );
      },
    );
  }
}
