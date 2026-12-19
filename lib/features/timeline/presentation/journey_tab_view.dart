import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/domain/journey.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../lifestyle/presentation/lifestyle_tab_view.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../settings/presentation/preferences_controller.dart';
import 'journey_calendar_view.dart';
import 'today_controller.dart';
import 'today_tab_view.dart';

enum _JourneySection { timeline, calendar, lifestyle }

/// Screens 39–41 — Unified Journey tab view.
/// Displays Journey Overview status (with Resume Journey when paused, zero
/// video credit cost displayed), quick navigation to Photo Gallery, Compare
/// Photos, and Transformation Videos, plus Timeline, Calendar, and Lifestyle.
class JourneyTabView extends StatefulWidget {
  const JourneyTabView({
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
  State<JourneyTabView> createState() => _JourneyTabViewState();
}

class _JourneyTabViewState extends State<JourneyTabView> {
  _JourneySection _section = _JourneySection.timeline;

  Future<void> _resumePausedJourney(Journey paused) async {
    final ok = await widget.journeys.setArchived(
      id: paused.id,
      archived: false,
      isPro: widget.isPro,
    );
    if (ok) widget.onSyncAll();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.journeys,
        widget.today,
        ?widget.capture,
      ]),
      builder: (context, _) {
        final active = widget.journeys.activeJourney;
        final paused =
            active == null && widget.journeys.archivedJourneys.isNotEmpty
            ? widget.journeys.archivedJourneys.first
            : null;
        final photoCount = widget.capture?.captures.length ?? 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Screen 39 — Journey Overview banner (Resume Journey when paused,
            // quick links to Gallery, Compare, Videos; strictly ZERO video cost).
            if (paused != null) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  borderRadius: SnaparaShape.card,
                  border: Border.all(color: context.hairlineColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SnaparaSpace.xs,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          Text(paused.title, style: context.cardTitle),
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
                                  fontWeight: FontWeight.w600,
                                  color: palette.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      SnaparaAction(
                        label: s.homeResumeJourneyAction,
                        icon: Icons.play_arrow_rounded,
                        onPressed: () => _resumePausedJourney(paused),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
            ] else if (active != null) ...[
              _JourneyQuickActionBar(
                photosLabel: s.journeyOverviewPhotosAction,
                photosBadge: photoCount > 0 ? '$photoCount' : null,
                onPhotosTap: () => context.push('/capture/archive'),
                compareLabel: s.journeyOverviewCompareAction,
                onCompareTap: () => context.push('/capture/compare'),
                videosLabel: s.journeyOverviewVideosAction,
                onVideosTap: () => context.push('/journey/videos'),
              ),
              const SizedBox(height: SnaparaSpace.md),
            ],
            SnaparaSegments<_JourneySection>(
              choices: {
                _JourneySection.timeline: s.showcaseTimeline,
                _JourneySection.calendar: s.journeySegmentCalendar,
                _JourneySection.lifestyle: s.showcaseLifestyle,
              },
              value: _section,
              onChanged: (next) => setState(() => _section = next),
            ),
            const SizedBox(height: SnaparaSpace.md),
            if (_section == _JourneySection.timeline)
              TodayTabView(
                journeys: widget.journeys,
                today: widget.today,
                lifestyle: widget.lifestyle,
                progress: widget.progress,
                preferences: widget.preferences,
                isPro: widget.isPro,
                onSyncAll: widget.onSyncAll,
                capture: widget.capture,
              )
            else if (_section == _JourneySection.calendar)
              JourneyCalendarView(
                journeys: widget.journeys,
                today: widget.today,
                capture: widget.capture,
              )
            else
              LifestyleTabView(
                journeys: widget.journeys,
                today: widget.today,
                lifestyle: widget.lifestyle,
                onSyncAll: widget.onSyncAll,
                isPro: widget.isPro,
                preferences: widget.preferences,
              ),
          ],
        );
      },
    );
  }
}

class _JourneyQuickActionBar extends StatelessWidget {
  const _JourneyQuickActionBar({
    required this.photosLabel,
    required this.photosBadge,
    required this.onPhotosTap,
    required this.compareLabel,
    required this.onCompareTap,
    required this.videosLabel,
    required this.onVideosTap,
  });

  final String photosLabel;
  final String? photosBadge;
  final VoidCallback onPhotosTap;
  final String compareLabel;
  final VoidCallback onCompareTap;
  final String videosLabel;
  final VoidCallback onVideosTap;

  @override
  Widget build(BuildContext context) {
    final items = [
      _OverviewLinkPill(
        icon: Icons.photo_library_outlined,
        label: photosLabel,
        badge: photosBadge,
        expanded: !context.expandedText,
        onTap: onPhotosTap,
      ),
      _OverviewLinkPill(
        icon: Icons.compare_outlined,
        label: compareLabel,
        expanded: !context.expandedText,
        onTap: onCompareTap,
      ),
      _OverviewLinkPill(
        icon: Icons.movie_outlined,
        label: videosLabel,
        expanded: !context.expandedText,
        onTap: onVideosTap,
      ),
    ];

    if (context.expandedText) {
      return Wrap(
        spacing: SnaparaSpace.xs,
        runSpacing: SnaparaSpace.xs,
        children: items,
      );
    }

    return Row(
      children: [
        Expanded(flex: 10, child: items[0]),
        const SizedBox(width: SnaparaSpace.xs),
        Expanded(flex: 10, child: items[1]),
        const SizedBox(width: SnaparaSpace.xs),
        Expanded(flex: 13, child: items[2]),
      ],
    );
  }
}

class _OverviewLinkPill extends StatelessWidget {
  const _OverviewLinkPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.expanded = false,
  });

  final IconData icon;
  final String label;
  final String? badge;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaShape.control,
        side: BorderSide(color: context.hairlineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.xs + 2,
              vertical: SnaparaSpace.xs,
            ),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: palette.onSurface),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: context.metadata.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 5),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.brandAccent,
                      borderRadius: SnaparaShape.pill,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        badge!,
                        style: context.metadata.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.pureBlack,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
