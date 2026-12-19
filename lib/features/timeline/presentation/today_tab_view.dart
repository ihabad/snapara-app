import 'package:go_router/go_router.dart';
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
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../lifestyle/presentation/lifestyle_editors.dart';
import '../../progress/domain/progress_records.dart';
import '../../progress/domain/unit_converter.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_editors.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/timeline_event.dart';
import '../presentation/today_controller.dart';

class TodayTabView extends StatefulWidget {
  const TodayTabView({
    required this.journeys,
    required this.today,
    required this.lifestyle,
    required this.progress,
    required this.preferences,
    required this.isPro,
    required this.onSyncAll,
    this.capture,
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final LifestyleController lifestyle;
  final ProgressController progress;
  final PreferencesController preferences;
  final bool isPro;
  final VoidCallback onSyncAll;
  final ProductionCaptureController? capture;

  @override
  State<TodayTabView> createState() => _TodayTabViewState();
}

class _TodayTabViewState extends State<TodayTabView> {
  String? _lastActiveJourneyId;

  Future<void> _openQuickLog(BuildContext context, Journey journey) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.showcaseQuickLog,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => ListenableBuilder(
        listenable: widget.preferences,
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
                  controller: widget.lifestyle,
                  journeyId: journey.id,
                  day: widget.today.selectedDate,
                );
                if (changed) widget.onSyncAll();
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
                  controller: widget.lifestyle,
                  journeyId: journey.id,
                  day: widget.today.selectedDate,
                );
                if (changed) widget.onSyncAll();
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
                  controller: widget.lifestyle,
                  journeyId: journey.id,
                  day: widget.today.selectedDate,
                );
                if (changed) widget.onSyncAll();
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
                  controller: widget.lifestyle,
                  journeyId: journey.id,
                );
                if (changed) widget.onSyncAll();
              },
            ),
            if (!widget.preferences.hideWeightTracking)
              SnaparaRow(
                icon: Icons.monitor_weight_outlined,
                title: s.weightAddAction,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  if (!context.mounted) return;
                  final changed = await showWeightEditorSheet(
                    context,
                    controller: widget.progress,
                    journeyId: journey.id,
                    unit: widget.preferences.weightUnit,
                    defaultDate: widget.today.selectedDate,
                  );
                  if (changed) widget.onSyncAll();
                },
              ),
            SnaparaRow(
              icon: Icons.height_rounded,
              title: s.heightLogAction,
              onTap: () async {
                Navigator.pop(sheetContext);
                if (!context.mounted) return;
                final latestHeight = widget.progress.allMeasurements
                    .where(
                      (m) => m.metricKey == MeasurementMetric.height.storageKey,
                    )
                    .lastOrNull;
                final changed = await showMeasurementEditorSheet(
                  context,
                  controller: widget.progress,
                  journeyId: journey.id,
                  unit: widget.preferences.lengthUnit,
                  defaultDate: widget.today.selectedDate,
                  initialMetricKey: MeasurementMetric.height.storageKey,
                  editing: latestHeight,
                );
                if (changed) widget.onSyncAll();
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
                  controller: widget.progress,
                  journeyId: journey.id,
                  unit: widget.preferences.lengthUnit,
                  defaultDate: widget.today.selectedDate,
                );
                if (changed) widget.onSyncAll();
              },
            ),
          ],
        ),
      ),
    );
  }

  CapturedPhoto? _findPhoto(String? mediaId) {
    final captures = widget.capture?.captures;
    if (mediaId == null || captures == null) return null;
    for (final item in captures) {
      if (item.id == mediaId) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final listenables = <Listenable>[
      widget.journeys,
      widget.today,
      widget.lifestyle,
      widget.progress,
      widget.preferences,
      ?widget.capture,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        if ((widget.journeys.loading || widget.today.loading) &&
            widget.today.summary == null) {
          return SnaparaState(
            kind: SnaparaStateKind.loading,
            title: s.workspaceLoading,
          );
        }
        if (widget.journeys.error != null &&
            widget.journeys.allJourneys.isEmpty) {
          return SnaparaState(
            kind: SnaparaStateKind.error,
            title: s.workspaceErrorTitle,
            message: s.workspaceErrorBody,
            action: SnaparaAction(
              label: s.labRetry,
              onPressed: widget.journeys.load,
            ),
          );
        }

        final activeJourney = widget.journeys.activeJourney;
        final transitionedToActive =
            _lastActiveJourneyId == null && activeJourney != null;
        _lastActiveJourneyId = activeJourney?.id;
        if (transitionedToActive) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final scrollable = Scrollable.maybeOf(context);
            if (scrollable != null &&
                scrollable.position.hasPixels &&
                scrollable.position.pixels != 0) {
              scrollable.position.jumpTo(0);
            }
          });
        }

        if (activeJourney == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.journeySetupHeader, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.md),
              JourneySetupForm(
                controller: widget.journeys,
                isPro: widget.isPro,
                preferences: widget.preferences,
                progress: widget.progress,
                onCompleted: widget.onSyncAll,
              ),
              if (widget.journeys.archivedJourneys.isNotEmpty) ...[
                const SizedBox(height: SnaparaSpace.md),
                SnaparaAction(
                  label: s.journeysManageTitle,
                  icon: Icons.inventory_2_outlined,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () async {
                    await showJourneyManagerSheet(
                      context,
                      controller: widget.journeys,
                      isPro: widget.isPro,
                    );
                    widget.onSyncAll();
                  },
                ),
              ],
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaStatus(
                s.privacyGuaranteeBody,
                icon: Icons.lock_outline_rounded,
              ),
            ],
          );
        }

        final selectedDate = widget.today.selectedDate;
        final summary = widget.today.summary;
        final dayCount = activeJourney.dayNumberOn(selectedDate);
        final durationLabel = activeJourney.durationDays == null
            ? s.journeyDayOpenEnded(dayCount)
            : s.journeyDayCount(dayCount, activeJourney.durationDays!);
        final progressValue = activeJourney.durationDays == null
            ? 0.45
            : (dayCount / activeJourney.durationDays!).clamp(0.05, 1.0);
        final statsLabel = s.journeyStatsDaysAndPhotos(
          summary?.activeDays ?? 0,
          summary?.photoCount ?? 0,
        );
        final events = summary?.events ?? const <TimelineEvent>[];
        final timeFmt = DateFormat.Hm(locale);
        final streakDays = summary?.streakDays ?? summary?.activeDays ?? 0;

        final capturedPosesToday = <CapturePose>{};
        final dayCaptures =
            widget.capture?.captures ?? const <CapturedPhoto>[];
        for (final item in dayCaptures) {
          if (item.journey == activeJourney.id &&
              item.takenAt.year == selectedDate.year &&
              item.takenAt.month == selectedDate.month &&
              item.takenAt.day == selectedDate.day) {
            capturedPosesToday.add(item.pose);
          }
        }
        if (capturedPosesToday.isEmpty &&
            events.any((e) => e.type == TimelineEventType.photo)) {
          capturedPosesToday.add(CapturePose.front);
        }

        final ld = widget.lifestyle.dayData;
        final nutritionLogged = ld.nutrition.isNotEmpty;
        final sleepLogged = ld.sleep.isNotEmpty;
        final activityLogged = ld.activities.isNotEmpty;
        final completedHabits = ld.habits
            .where((h) => h.completedToday >= h.targetPerDay)
            .length;
        final lifestyleDone =
            (nutritionLogged ? 1 : 0) +
            (sleepLogged ? 1 : 0) +
            (activityLogged ? 1 : 0) +
            (completedHabits > 0 ? 1 : 0);

        final weights = widget.progress.allWeights;
        final latestWeightLabel = weights.isEmpty
            ? '--'
            : UnitConverter.formatWeight(
                weights.last.weightGrams,
                widget.preferences.weightUnit,
                locale: locale,
              );
        final latestHeight = widget.progress.allMeasurements
            .where((m) => m.metricKey == MeasurementMetric.height.storageKey)
            .lastOrNull;
        final latestHeightLabel = latestHeight == null
            ? '--'
            : UnitConverter.formatLength(
                latestHeight.valueMillimeters,
                widget.preferences.lengthUnit,
                locale: locale,
              );
        final hasWeightToday = weights.any(
          (w) =>
              w.recordedAt.year == selectedDate.year &&
              w.recordedAt.month == selectedDate.month &&
              w.recordedAt.day == selectedDate.day,
        );
        final hasMeasurementToday = widget.progress.allMeasurements.any(
          (m) =>
              m.recordedAt.year == selectedDate.year &&
              m.recordedAt.month == selectedDate.month &&
              m.recordedAt.day == selectedDate.day,
        );
        final bodyLoggedToday = widget.preferences.hideWeightTracking
            ? hasMeasurementToday
            : (hasWeightToday || hasMeasurementToday);

        const totalDailyTasks = 4;
        var completedDailyTasks = 0;
        if (capturedPosesToday.isNotEmpty ||
            ((summary?.photoCount ?? 0) > 0 &&
                events.any((e) => e.type == TimelineEventType.photo))) {
          completedDailyTasks++;
        }
        if (bodyLoggedToday) completedDailyTasks++;
        if (nutritionLogged || sleepLogged || activityLogged) {
          completedDailyTasks++;
        }
        if (completedHabits > 0 ||
            events.any((e) => e.type == TimelineEventType.habit)) {
          completedDailyTasks++;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.xs,
              children: [
                SnaparaHeading(s.showcaseTodayTitle, page: true),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: context.palette.primary.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: context.palette.primary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          s.todayStreakBadge(streakDays),
                          overflow: TextOverflow.ellipsis,
                          style: context.metadata.copyWith(
                            color: context.palette.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            _ActiveJourneyCard(
              title: activeJourney.title,
              durationLabel: durationLabel,
              subtitle:
                  '${DomainLabels.goalType(s, activeJourney.goalType)} · $statsLabel',
              progressValue: progressValue,
              switchLabel: s.journeySwitchAction,
              manageSemantics: s.journeysManageTitle,
              onSwitch: () async {
                await showJourneyManagerSheet(
                  context,
                  controller: widget.journeys,
                  isPro: widget.isPro,
                );
                widget.onSyncAll();
              },
            ),
            const SizedBox(height: SnaparaSpace.lg),
            _PoseCheckInCard(
              title: s.todayPoseCheckInTitle,
              captureLabel: s.showcaseCapture,
              capturedPoses: capturedPosesToday,
              poseLabelBuilder: (pose) => DomainLabels.capturePose(s, pose),
              onTapPose: (pose) {
                if (widget.capture != null) {
                  context.push('/capture/camera?pose=${pose.name}');
                } else {
                  context.go(SnaparaTab.smartCamera.path);
                }
              },
              onCapturePressed: () => context.go(SnaparaTab.smartCamera.path),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            _TodayQuickLogCard(
              title: s.showcaseQuickLog,
              weightLabel: s.todayQuickLogWeightRow,
              weightValue: latestWeightLabel,
              hideWeight: widget.preferences.hideWeightTracking,
              heightLabel: s.heightSectionTitle,
              heightValue: latestHeightLabel,
              habitsNutritionLabel: s.todayQuickLogHabitsNutritionRow,
              habitsNutritionValue: s.todayQuickLogLoggedCount(
                lifestyleDone,
                4,
              ),
              logCheckInLabel: s.todayLogCheckInAction,
              onOpenQuickLog: () => _openQuickLog(context, activeJourney),
              onTapWeight: () async {
                final changed = await showWeightEditorSheet(
                  context,
                  controller: widget.progress,
                  journeyId: activeJourney.id,
                  unit: widget.preferences.weightUnit,
                  defaultDate: selectedDate,
                );
                if (changed) widget.onSyncAll();
              },
              onTapHeight: () async {
                final changed = await showMeasurementEditorSheet(
                  context,
                  controller: widget.progress,
                  journeyId: activeJourney.id,
                  unit: widget.preferences.lengthUnit,
                  defaultDate: selectedDate,
                  initialMetricKey: MeasurementMetric.height.storageKey,
                  editing: latestHeight,
                );
                if (changed) widget.onSyncAll();
              },
              onTapLifestyle: () => context.go(SnaparaTab.journey.path),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            _DailySummaryCard(
              title: s.todayDailySummaryTitle,
              progressLabel: s.todayProgressTodayLabel,
              completed: completedDailyTasks,
              total: totalDailyTasks,
              tasksLabel: s.todayTasksCompleted(
                completedDailyTasks,
                totalDailyTasks,
              ),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            SelectableWeekStrip(
              selectedDate: selectedDate,
              anchorToday: DateTime.now(),
              onSelected: (day) {
                widget.today.selectDate(day, journeyId: activeJourney.id);
                widget.lifestyle.load(journeyId: activeJourney.id, day: day);
              },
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormat.MMMMEEEEd(locale).format(selectedDate),
                            style: context.metadata,
                          ),
                        ),
                        Text(s.showcaseTimeline, style: context.metadata),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    if (events.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: SnaparaSpace.lg,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_note_outlined,
                              size: 28,
                              color: context.palette.onSurfaceVariant,
                            ),
                            const SizedBox(height: SnaparaSpace.sm),
                            Text(
                              s.todayNoLogsForDay,
                              textAlign: TextAlign.center,
                              style: context.secondaryText,
                            ),
                            const SizedBox(height: SnaparaSpace.md),
                            SnaparaAction(
                              label: s.showcaseQuickLog,
                              icon: Icons.add_rounded,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () =>
                                  _openQuickLog(context, activeJourney),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, event) in events.indexed)
                            _TimelineRailRow(
                              event: event,
                              title:
                                  event.summary ??
                                  DomainLabels.timelineTitle(s, event),
                              subtitle:
                                  '${DomainLabels.timelineTitle(s, event)} · ${timeFmt.format(event.occurredAt)}',
                              isLast: index == events.length - 1,
                              capture: widget.capture,
                              photo: event.type == TimelineEventType.photo
                                  ? _findPhoto(event.mediaId)
                                  : null,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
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

class _ActiveJourneyCard extends StatelessWidget {
  const _ActiveJourneyCard({
    required this.title,
    required this.durationLabel,
    required this.subtitle,
    required this.progressValue,
    required this.switchLabel,
    required this.manageSemantics,
    required this.onSwitch,
  });

  final String title;
  final String durationLabel;
  final String subtitle;
  final double progressValue;
  final String switchLabel;
  final String manageSemantics;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) => DecoratedBox(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: Text(title, style: context.sectionTitle)),
              const SizedBox(width: SnaparaSpace.sm),
              Semantics(
                button: true,
                label: manageSemantics,
                child: Material(
                  color: context.palette.primary,
                  borderRadius: BorderRadius.circular(24),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onSwitch,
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
                              switchLabel,
                              style: context.secondaryText.copyWith(
                                color: context.palette.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: context.palette.onPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  value: progressValue,
                  strokeWidth: 3,
                  color: context.accentInk,
                  backgroundColor: context.palette.outlineVariant.withValues(
                    alpha: 0.35,
                  ),
                ),
              ),
              const SizedBox(width: SnaparaSpace.sm),
              Expanded(
                child: Text(
                  durationLabel,
                  style: context.readingText.copyWith(
                    color: context.palette.onSurfaceVariant,
                    fontFeatures: context.metadata.fontFeatures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.xs),
          Text(subtitle, style: context.secondaryText),
        ],
      ),
    ),
  );
}

class _PoseCheckInCard extends StatelessWidget {
  const _PoseCheckInCard({
    required this.title,
    required this.captureLabel,
    required this.capturedPoses,
    required this.poseLabelBuilder,
    required this.onTapPose,
    required this.onCapturePressed,
  });

  final String title;
  final String captureLabel;
  final Set<CapturePose> capturedPoses;
  final String Function(CapturePose) poseLabelBuilder;
  final ValueChanged<CapturePose> onTapPose;
  final VoidCallback onCapturePressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: context.sectionTitle),
            const SizedBox(height: SnaparaSpace.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns =
                    context.expandedText || constraints.maxWidth < 310;
                final tiles = [
                  for (final pose in CapturePose.values)
                    _PoseCheckInTile(
                      pose: pose,
                      label: poseLabelBuilder(pose),
                      captured: capturedPoses.contains(pose),
                      onTap: () => onTapPose(pose),
                    ),
                ];
                if (twoColumns) {
                  final tileWidth = (constraints.maxWidth - SnaparaSpace.sm) / 2;
                  return Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      for (final tile in tiles)
                        SizedBox(width: tileWidth, child: tile),
                    ],
                  );
                }
                return Row(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      Expanded(child: tiles[i]),
                      if (i < tiles.length - 1)
                        const SizedBox(width: SnaparaSpace.sm),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: captureLabel,
              onPressed: onCapturePressed,
            ),
          ],
        ),
      ),
    );
  }
}

class _PoseCheckInTile extends StatelessWidget {
  const _PoseCheckInTile({
    required this.pose,
    required this.label,
    required this.captured,
    required this.onTap,
  });

  final CapturePose pose;
  final String label;
  final bool captured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: SnaparaShape.control,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: captured
                        ? palette.surfaceContainer
                        : palette.surfaceContainerLowest,
                    borderRadius: SnaparaShape.control,
                    border: Border.all(
                      color: captured
                          ? palette.outlineVariant
                          : palette.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          pose == CapturePose.left || pose == CapturePose.right
                              ? Icons.accessibility_new_rounded
                              : Icons.person_outline_rounded,
                          size: 30,
                          color: captured
                              ? palette.onSurface
                              : palette.onSurfaceVariant,
                        ),
                      ),
                      PositionedDirectional(
                        top: 5,
                        end: 5,
                        child: Icon(
                          captured
                              ? Icons.check_circle_rounded
                              : Icons.add_rounded,
                          size: 16,
                          color: captured
                              ? palette.primary
                              : palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.metadata.copyWith(
                  color: captured
                      ? palette.onSurface
                      : palette.onSurfaceVariant,
                  fontWeight: captured ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayQuickLogCard extends StatelessWidget {
  const _TodayQuickLogCard({
    required this.title,
    required this.weightLabel,
    required this.weightValue,
    required this.hideWeight,
    required this.heightLabel,
    required this.heightValue,
    required this.habitsNutritionLabel,
    required this.habitsNutritionValue,
    required this.logCheckInLabel,
    required this.onOpenQuickLog,
    required this.onTapWeight,
    required this.onTapHeight,
    required this.onTapLifestyle,
  });

  final String title;
  final String weightLabel;
  final String weightValue;
  final bool hideWeight;
  final String heightLabel;
  final String heightValue;
  final String habitsNutritionLabel;
  final String habitsNutritionValue;
  final String logCheckInLabel;
  final VoidCallback onOpenQuickLog;
  final VoidCallback onTapWeight;
  final VoidCallback onTapHeight;
  final VoidCallback onTapLifestyle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onOpenQuickLog,
              borderRadius: SnaparaShape.control,
              splashFactory: NoSplash.splashFactory,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SnaparaSpace.minTarget,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: context.sectionTitle)),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            if (!hideWeight) ...[
              _QuickLogNavRow(
                icon: Icons.monitor_weight_outlined,
                label: weightLabel,
                value: weightValue,
                tabularValue: true,
                onTap: onTapWeight,
              ),
              const SnaparaDivider(),
            ],
            _QuickLogNavRow(
              icon: Icons.height_rounded,
              label: heightLabel,
              value: heightValue,
              tabularValue: true,
              onTap: onTapHeight,
            ),
            const SnaparaDivider(),
            _QuickLogNavRow(
              icon: Icons.check_box_outlined,
              label: habitsNutritionLabel,
              value: habitsNutritionValue,
              onTap: onTapLifestyle,
            ),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: logCheckInLabel,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: onOpenQuickLog,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickLogNavRow extends StatelessWidget {
  const _QuickLogNavRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.tabularValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool tabularValue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final valueStyle = context.secondaryText.copyWith(
      color: palette.onSurfaceVariant,
      fontFeatures: tabularValue ? context.metadata.fontFeatures : null,
    );
    return InkWell(
      onTap: onTap,
      borderRadius: SnaparaShape.control,
      splashFactory: NoSplash.splashFactory,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (context.expandedText || constraints.maxWidth < 270) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: palette.onSurfaceVariant),
                    const SizedBox(width: SnaparaSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: context.readingText),
                          const SizedBox(height: 2),
                          Text(value, style: valueStyle),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.onSurfaceVariant,
                    ),
                  ],
                ),
              );
            }
            return Row(
              children: [
                Icon(icon, size: 18, color: palette.onSurfaceVariant),
                const SizedBox(width: SnaparaSpace.sm),
                Expanded(child: Text(label, style: context.readingText)),
                const SizedBox(width: SnaparaSpace.sm),
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: valueStyle,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: palette.onSurfaceVariant,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DailySummaryCard extends StatelessWidget {
  const _DailySummaryCard({
    required this.title,
    required this.progressLabel,
    required this.completed,
    required this.total,
    required this.tasksLabel,
  });

  final String title;
  final String progressLabel;
  final int completed;
  final int total;
  final String tasksLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    final pct = (ratio * 100).round();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: context.sectionTitle),
            const SizedBox(height: SnaparaSpace.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    progressLabel,
                    style: context.readingText,
                  ),
                ),
                Text(
                  '$pct%',
                  style: context.secondaryText.copyWith(
                    color: palette.primary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: context.metadata.fontFeatures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: palette.primary,
                backgroundColor: palette.surfaceContainerHigh,
              ),
            ),
            const SizedBox(height: SnaparaSpace.xs),
            Text(
              tasksLabel,
              style: context.metadata.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRailRow extends StatelessWidget {
  const _TimelineRailRow({
    required this.event,
    required this.title,
    required this.subtitle,
    required this.isLast,
    this.capture,
    this.photo,
  });

  final TimelineEvent event;
  final String title;
  final String subtitle;
  final bool isLast;
  final ProductionCaptureController? capture;
  final CapturedPhoto? photo;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: context.accentInk,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Center(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: context.palette.outlineVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: SnaparaSpace.sm),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : SnaparaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 2),
                      child: Icon(
                        DomainLabels.timelineIcon(event.type),
                        size: 18,
                        color: context.palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: SnaparaSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: context.readingText.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(subtitle, style: context.secondaryText),
                        ],
                      ),
                    ),
                  ],
                ),
                if (event.type == TimelineEventType.photo &&
                    event.mediaId != null) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  ClipRRect(
                    borderRadius: SnaparaShape.control,
                    child: SizedBox(
                      height: 112,
                      width: 164,
                      child: photo != null && capture != null
                          ? InkWell(
                              onTap: () => context.push('/capture/archive'),
                              child: VaultPhotoThumbnail(
                                capture: photo!,
                                controller: capture!,
                                semanticLabel: title,
                              ),
                            )
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: context.palette.surfaceContainerHigh,
                                border: Border.all(
                                  color: context.palette.outlineVariant
                                      .withValues(alpha: 0.65),
                                ),
                                borderRadius: SnaparaShape.control,
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 28,
                                  color: context.palette.onSurfaceVariant,
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
