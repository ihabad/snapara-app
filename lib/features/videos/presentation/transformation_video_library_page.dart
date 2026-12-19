import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/domain/capture_media.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../reports/presentation/reports_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import '../domain/transformation_video.dart';
import 'transformation_video_controller.dart';

/// Screen 47 — Transformation Video Library.
///
/// Displays saved on-device transformation videos with a single cover image,
/// centered play button, title, creation date, and actual duration (max 60s).
class TransformationVideoLibraryPage extends StatelessWidget {
  const TransformationVideoLibraryPage({
    required this.videos,
    required this.reports,
    required this.capture,
    super.key,
  });

  final TransformationVideoController videos;
  final ReportsController reports;
  final ProductionCaptureController capture;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([videos, reports, capture]),
      builder: (context, _) {
        final savedVideos = videos.savedVideosFrom(reports);
        final photoById = <String, CapturedPhoto>{
          for (final photo in capture.captures) photo.id: photo,
        };

        return SnaparaScaffold(
          dock: const SnaparaTabDock(selectedTab: SnaparaTab.journey),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaTopBar(
                leading: BackButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(SnaparaTab.journey.path);
                    }
                  },
                ),
                title: s.videosLibraryTitle,
              ),
              Text(s.videosLibrarySubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaAction(
                label: s.videosCreateAction,
                icon: Icons.movie_creation_outlined,
                onPressed: () => context.push('/journey/videos/create'),
              ),
              const SizedBox(height: SnaparaSpace.xl),
              if (savedVideos.isEmpty)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.videosLibraryEmptyTitle,
                  message: s.videosLibraryEmptyBody,
                )
              else
                for (final record in savedVideos) ...[
                  _VideoLibraryCard(
                    record: record,
                    coverPhoto: record.coverPhotoId == null
                        ? null
                        : photoById[record.coverPhotoId],
                    capture: capture,
                    locale: locale,
                    onPlay: () =>
                        context.push('/journey/videos/${record.id}/play'),
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _VideoLibraryCard extends StatelessWidget {
  const _VideoLibraryCard({
    required this.record,
    required this.coverPhoto,
    required this.capture,
    required this.locale,
    required this.onPlay,
  });

  final TransformationVideoRecord record;
  final CapturedPhoto? coverPhoto;
  final ProductionCaptureController capture;
  final String locale;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final createdLabel = DateFormat.yMMMd(
      locale,
    ).format(record.createdAt.toLocal());
    final durationLabel = s.videosDurationMaxBadge(
      record.durationSeconds.clamp(1, kTransformationVideoMaxSeconds),
    );

    return SnaparaSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPlay,
          borderRadius: SnaparaShape.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Single cover image with centered play button (never 4 side-by-side images).
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (coverPhoto != null)
                        VaultPhotoThumbnail(
                          capture: coverPhoto!,
                          controller: capture,
                          semanticLabel: record.title,
                        )
                      else
                        Container(
                          color: context.palette.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.movie_outlined,
                            size: 40,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      Container(
                        color: Colors.black.withValues(alpha: 0.28),
                        alignment: Alignment.center,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppTheme.brandAccent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            size: 32,
                            color: AppTheme.pureBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(SnaparaSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Wrap(
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(createdLabel, style: context.metadata),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainerHighest,
                            borderRadius: SnaparaShape.pill,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            child: Text(
                              durationLabel,
                              style: context.metadata.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
