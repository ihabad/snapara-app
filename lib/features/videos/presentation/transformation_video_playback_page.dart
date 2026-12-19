import 'dart:async';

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

/// Screen 53 — Transformation Video Playback (capped at 60s max).
class TransformationVideoPlaybackPage extends StatefulWidget {
  const TransformationVideoPlaybackPage({
    required this.videoId,
    required this.videos,
    required this.reports,
    required this.capture,
    super.key,
  });

  final String videoId;
  final TransformationVideoController videos;
  final ReportsController reports;
  final ProductionCaptureController capture;

  @override
  State<TransformationVideoPlaybackPage> createState() =>
      _TransformationVideoPlaybackPageState();
}

class _TransformationVideoPlaybackPageState
    extends State<TransformationVideoPlaybackPage> {
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _playing = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlayback(int maxDurationSeconds) {
    final cappedMax = maxDurationSeconds.clamp(1, kTransformationVideoMaxSeconds);
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_elapsedSeconds >= cappedMax) {
      _elapsedSeconds = 0;
    }
    setState(() => _playing = true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_elapsedSeconds + 1 >= cappedMax) {
        _timer?.cancel();
        setState(() {
          _elapsedSeconds = cappedMax;
          _playing = false;
        });
      } else {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  String _formatSeconds(int total) {
    final clamped = total.clamp(0, kTransformationVideoMaxSeconds);
    final mins = clamped ~/ 60;
    final secs = clamped % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.videos, widget.reports, widget.capture]),
      builder: (context, _) {
        final saved = widget.videos.savedVideosFrom(widget.reports);
        final record = saved.cast<TransformationVideoRecord?>().firstWhere(
          (v) => v?.id == widget.videoId,
          orElse: () => null,
        );

        if (record == null) {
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
                        context.go('/journey/videos');
                      }
                    },
                  ),
                  title: s.videosPlaybackTitle,
                ),
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.videosLibraryEmptyTitle,
                  action: SnaparaAction(
                    label: s.showcaseBack,
                    onPressed: () => context.go('/journey/videos'),
                  ),
                ),
              ],
            ),
          );
        }

        final photoById = <String, CapturedPhoto>{
          for (final photo in widget.capture.captures) photo.id: photo,
        };
        final frames = <CapturedPhoto>[
          for (final id in record.photoIds)
            if (photoById[id] != null) photoById[id]!,
        ]..sort((a, b) => a.takenAt.compareTo(b.takenAt));

        if (frames.isEmpty &&
            record.coverPhotoId != null &&
            photoById[record.coverPhotoId] != null) {
          frames.add(photoById[record.coverPhotoId]!);
        }

        final cappedDuration = record.durationSeconds.clamp(
          1,
          kTransformationVideoMaxSeconds,
        );
        final clampedElapsed = _elapsedSeconds.clamp(0, cappedDuration);
        final activeFrame = frames.isEmpty
            ? null
            : frames[((clampedElapsed / cappedDuration) * frames.length)
                  .floor()
                  .clamp(0, frames.length - 1)];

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
                      context.go('/journey/videos');
                    }
                  },
                ),
                title: record.title,
              ),
              Wrap(
                spacing: SnaparaSpace.sm,
                runSpacing: SnaparaSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    DateFormat.yMMMd(locale).format(record.createdAt.toLocal()),
                    style: context.metadata,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.brandAccent,
                      borderRadius: SnaparaShape.pill,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      child: Text(
                        s.videosDurationMaxBadge(cappedDuration),
                        style: context.metadata.copyWith(
                          color: AppTheme.pureBlack,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              ClipRRect(
                borderRadius: SnaparaShape.card,
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (activeFrame != null)
                        VaultPhotoThumbnail(
                          capture: activeFrame,
                          controller: widget.capture,
                          semanticLabel: record.title,
                        )
                      else
                        Container(
                          color: context.palette.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.movie_outlined,
                            size: 48,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      if (activeFrame != null)
                        PositionedDirectional(
                          bottom: SnaparaSpace.sm,
                          start: SnaparaSpace.sm,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: SnaparaShape.pill,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Text(
                                DateFormat.yMMMd(
                                  locale,
                                ).format(activeFrame.takenAt.toLocal()),
                                style: context.metadata.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Slider(
                value: clampedElapsed.toDouble(),
                min: 0,
                max: cappedDuration.toDouble(),
                onChanged: (value) {
                  setState(() => _elapsedSeconds = value.round());
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatSeconds(clampedElapsed), style: context.metadata),
                  Text(_formatSeconds(cappedDuration), style: context.metadata),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaAction(
                label: _playing ? s.videosPauseAction : s.videosPlayAction,
                icon: _playing
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onPressed: () => _togglePlayback(cappedDuration),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Text(s.videosPlaybackMaxNote, style: context.metadata),
            ],
          ),
        );
      },
    );
  }
}
