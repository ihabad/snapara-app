import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/domain/journey.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../timeline/presentation/today_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';

/// Screen 10 — Home (Locked Layout).
/// Contains ONLY:
/// 1. Personalized "Welcome back" greeting
/// 2. Prominent "Create My Mirror" primary focus card
/// 3. "My Journey" card (current/remaining days, progress, last/next check-in,
///    Resume Journey when paused, honest empty state for new users)
/// Strictly excludes credits, pricing, food/water stats, and extra dashboards.
class HomeTabView extends StatelessWidget {
  const HomeTabView({
    required this.preferences,
    required this.isPro,
    required this.onSyncAll,
    this.displayName,
    this.journeys,
    this.today,
    this.progress,
    this.capture,
    super.key,
  });

  final String? displayName;
  final JourneyController? journeys;
  final TodayController? today;
  final ProgressController? progress;
  final ProductionCaptureController? capture;
  final PreferencesController preferences;
  final bool isPro;
  final VoidCallback onSyncAll;

  DateTime? _latestCheckInAt() {
    DateTime? latest;
    final photos = capture?.captures;
    if (photos != null && photos.isNotEmpty) {
      latest = photos.first.takenAt;
      for (final photo in photos) {
        if (photo.takenAt.isAfter(latest!)) latest = photo.takenAt;
      }
    }
    final events = today?.summary?.events;
    if (events != null) {
      for (final event in events) {
        if (event.type == TimelineEventType.journeyStarted) continue;
        if (latest == null || event.occurredAt.isAfter(latest)) {
          latest = event.occurredAt;
        }
      }
    }
    return latest;
  }

  String _nextCheckInLabel(AppLocalizations s, String locale) {
    if (!preferences.dailyCheckInEnabled) {
      return s.homeNextCheckInAnytime;
    }
    final sample = DateTime(
      2026,
      1,
      1,
      preferences.dailyCheckInHour,
      preferences.dailyCheckInMinute,
    );
    final formatted = DateFormat.jm(locale).format(sample);
    return s.homeNextCheckInScheduled(formatted);
  }

  Future<void> _startFirstJourney(BuildContext context) async {
    final controller = journeys;
    if (controller == null) {
      context.go(SnaparaTab.journey.path);
      return;
    }
    await showJourneyEditorSheet(
      context,
      controller: controller,
      isPro: isPro,
      preferences: preferences,
    );
    onSyncAll();
  }

  Future<void> _resumePausedJourney(Journey paused) async {
    final controller = journeys;
    if (controller == null) return;
    final ok = await controller.setArchived(
      id: paused.id,
      archived: false,
      isPro: isPro,
    );
    if (ok) onSyncAll();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final listenables = <Listenable>[
      preferences,
      ?journeys,
      ?today,
      ?capture,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final trimmedName = displayName?.trim();
        final greeting = (trimmedName != null && trimmedName.isNotEmpty)
            ? s.homeWelcomeBackName(trimmedName)
            : s.homeWelcomeBack;

        final mirrorConfigured =
            preferences.bodyProfileCompleted &&
            preferences.cameraPrivacyAcknowledged;
        final activeJourney = journeys?.activeJourney;
        final pausedJourney =
            activeJourney == null &&
                (journeys?.archivedJourneys.isNotEmpty ?? false)
            ? journeys!.archivedJourneys.first
            : null;
        final loadingJourney =
            (journeys?.loading ?? false) &&
            (journeys?.allJourneys.isEmpty ?? true);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: SnaparaSpace.xs),
            SnaparaHeading(greeting, page: true),
            const SizedBox(height: SnaparaSpace.xl),
            _CreateMirrorHeroCard(
              title: s.homeCreateMirrorTitle,
              body: s.homeCreateMirrorBody,
              actionLabel: mirrorConfigured
                  ? s.homeOpenMirrorAction
                  : s.homeCreateMirrorAction,
              onPressed: () {
                if (mirrorConfigured) {
                  context.go(SnaparaTab.mirror.path);
                } else {
                  context.push('/onboarding/profile');
                }
              },
            ),
            const SizedBox(height: SnaparaSpace.xl),
            SnaparaHeading(s.homeMyJourneyTitle),
            const SizedBox(height: SnaparaSpace.md),
            if (loadingJourney)
              SnaparaState(
                kind: SnaparaStateKind.loading,
                title: s.workspaceLoading,
              )
            else if (activeJourney != null)
              _ActiveJourneyHomeCard(
                journey: activeJourney,
                locale: locale,
                lastCheckInAt: _latestCheckInAt(),
                nextCheckInText: _nextCheckInLabel(s, locale),
                onOpenJourney: () => context.go(SnaparaTab.journey.path),
              )
            else if (pausedJourney != null)
              _PausedJourneyHomeCard(
                journey: pausedJourney,
                onResume: () => _resumePausedJourney(pausedJourney),
              )
            else
              _EmptyJourneyHomeCard(
                onStartJourney: () => _startFirstJourney(context),
              ),
            const SizedBox(height: SnaparaSpace.lg),
          ],
        );
      },
    );
  }
}

class _CreateMirrorHeroCard extends StatelessWidget {
  const _CreateMirrorHeroCard({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? palette.surfaceContainer : AppTheme.pureWhite,
        borderRadius: SnaparaShape.card,
        border: Border.all(color: context.hairlineColor),
        boxShadow: context.subtleCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.brandAccent,
                    borderRadius: SnaparaShape.control,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_mosaic_outlined,
                    size: 24,
                    color: AppTheme.pureBlack,
                  ),
                ),
                const SizedBox(width: SnaparaSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.sectionTitle.copyWith(fontSize: 22),
                      ),
                      const SizedBox(height: SnaparaSpace.xs),
                      Text(body, style: context.secondaryText),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.xl),
            SnaparaAction(
              label: actionLabel,
              icon: Icons.arrow_forward_rounded,
              onPressed: onPressed,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveJourneyHomeCard extends StatelessWidget {
  const _ActiveJourneyHomeCard({
    required this.journey,
    required this.locale,
    required this.lastCheckInAt,
    required this.nextCheckInText,
    required this.onOpenJourney,
  });

  final Journey journey;
  final String locale;
  final DateTime? lastCheckInAt;
  final String nextCheckInText;
  final VoidCallback onOpenJourney;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final currentDay = journey.dayNumberOn(DateTime.now());
    final duration = journey.durationDays;
    final remaining = duration == null
        ? null
        : (duration - currentDay).clamp(0, duration);
    final progress = duration == null || duration <= 0
        ? null
        : (currentDay / duration).clamp(0.0, 1.0);
    final lastCheckInText = lastCheckInAt == null
        ? s.homeNoCheckInYet
        : DateFormat.yMMMd(locale).format(lastCheckInAt!.toLocal());

    return Material(
      color: palette.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaShape.card,
        side: BorderSide(color: context.hairlineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenJourney,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.all(SnaparaSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(journey.title, style: context.cardTitle),
                        const SizedBox(height: 2),
                        Text(
                          DomainLabels.goalType(s, journey.goalType),
                          style: context.metadata,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: palette.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: SnaparaSpace.sm,
                runSpacing: SnaparaSpace.xs,
                children: [
                  Text(
                    duration != null
                        ? s.homeJourneyDayProgress(currentDay, duration)
                        : s.homeJourneyDayCount(currentDay),
                    style: context.sectionTitle.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (remaining != null)
                    Text(
                      s.homeJourneyRemainingDays(remaining),
                      style: context.secondaryText.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              if (progress != null) ...[
                const SizedBox(height: SnaparaSpace.sm + 2),
                ClipRRect(
                  borderRadius: SnaparaShape.pill,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: context.accentInk,
                    backgroundColor: palette.surfaceContainerHigh,
                  ),
                ),
              ],
              const SizedBox(height: SnaparaSpace.lg),
              const SnaparaDivider(),
              const SizedBox(height: SnaparaSpace.md),
              _CheckInMetaRow(
                label: s.homeLastCheckInLabel,
                value: lastCheckInText,
              ),
              const SizedBox(height: SnaparaSpace.xs + 2),
              _CheckInMetaRow(
                label: s.homeNextCheckInLabel,
                value: nextCheckInText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckInMetaRow extends StatelessWidget {
  const _CheckInMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: SnaparaSpace.sm,
    runSpacing: 2,
    children: [
      Text(label, style: context.secondaryText),
      Text(
        value,
        style: context.secondaryText.copyWith(
          color: context.palette.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

class _PausedJourneyHomeCard extends StatelessWidget {
  const _PausedJourneyHomeCard({required this.journey, required this.onResume});

  final Journey journey;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.card,
        border: Border.all(color: context.hairlineColor),
        boxShadow: context.subtleCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(journey.title, style: context.cardTitle)),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerHigh,
                    borderRadius: SnaparaShape.pill,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      s.homeJourneyPausedBadge,
                      style: context.metadata.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Text(s.homeJourneyPausedBody, style: context.secondaryText),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaAction(
              label: s.homeResumeJourneyAction,
              icon: Icons.play_arrow_rounded,
              onPressed: onResume,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyJourneyHomeCard extends StatelessWidget {
  const _EmptyJourneyHomeCard({required this.onStartJourney});

  final VoidCallback onStartJourney;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.card,
        border: Border.all(color: context.hairlineColor),
        boxShadow: context.subtleCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.homeJourneyEmptyTitle, style: context.cardTitle),
            const SizedBox(height: SnaparaSpace.xs + 2),
            Text(s.homeJourneyEmptyBody, style: context.secondaryText),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaAction(
              label: s.homeStartJourneyAction,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              icon: Icons.add_rounded,
              onPressed: onStartJourney,
            ),
          ],
        ),
      ),
    );
  }
}
