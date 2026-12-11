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

  CapturedPhoto? _findPhoto(String? mediaId) {
    final captures = capture?.captures;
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
      journeys,
      today,
      preferences,
      ?capture,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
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
              Text(s.journeySetupHeader, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.md),
              JourneySetupForm(
                controller: journeys,
                isPro: isPro,
                onCompleted: onSyncAll,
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
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaStatus(
                s.privacyGuaranteeBody,
                icon: Icons.lock_outline_rounded,
              ),
            ],
          );
        }

        final selectedDate = today.selectedDate;
        final summary = today.summary;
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                  controller: journeys,
                  isPro: isPro,
                );
                onSyncAll();
              },
            ),
            const SizedBox(height: SnaparaSpace.lg),
            SelectableWeekStrip(
              selectedDate: selectedDate,
              anchorToday: DateTime.now(),
              onSelected: (day) {
                today.selectDate(day, journeyId: activeJourney.id);
                lifestyle.load(journeyId: activeJourney.id, day: day);
              },
            ),
            const SizedBox(height: SnaparaSpace.lg),
            _TodayPrimaryActions(
              captureLabel: s.showcaseCapture,
              quickLogLabel: s.showcaseQuickLog,
              onCapture: () => context.go(SnaparaTab.capture.path),
              onQuickLog: () => _openQuickLog(context, activeJourney),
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
                              capture: capture,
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

class _TodayPrimaryActions extends StatelessWidget {
  const _TodayPrimaryActions({
    required this.captureLabel,
    required this.quickLogLabel,
    required this.onCapture,
    required this.onQuickLog,
  });

  final String captureLabel;
  final String quickLogLabel;
  final VoidCallback onCapture;
  final VoidCallback onQuickLog;

  @override
  Widget build(BuildContext context) {
    final captureBtn = SnaparaAction(
      label: captureLabel,
      icon: Icons.camera_alt_outlined,
      onPressed: onCapture,
    );
    final quickLogBtn = Semantics(
      button: true,
      child: Material(
        color: context.palette.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: BorderSide(color: context.accentInk, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onQuickLog,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.lg,
                vertical: SnaparaSpace.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 19,
                    color: context.accentInk,
                    applyTextScaling: false,
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Flexible(
                    child: Text(
                      quickLogLabel,
                      textAlign: TextAlign.center,
                      style: context.readingText.copyWith(
                        color: context.palette.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (context.expandedText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          captureBtn,
          const SizedBox(height: SnaparaSpace.sm),
          quickLogBtn,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: captureBtn),
        const SizedBox(width: SnaparaSpace.md),
        Expanded(child: quickLogBtn),
      ],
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
