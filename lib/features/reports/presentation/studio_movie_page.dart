import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../progress/domain/unit_converter.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/studio_models.dart';
import 'reports_controller.dart';

class ProductionStudioMoviePage extends StatefulWidget {
  const ProductionStudioMoviePage({
    required this.reports,
    required this.capture,
    required this.preferences,
    required this.isPro,
    super.key,
  });

  final ReportsController reports;
  final ProductionCaptureController capture;
  final PreferencesController preferences;
  final bool isPro;

  @override
  State<ProductionStudioMoviePage> createState() =>
      _ProductionStudioMoviePageState();
}

class _ProductionStudioMoviePageState extends State<ProductionStudioMoviePage> {
  Timer? _previewTimer;
  int _previewIndex = 0;
  bool _playing = false;

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  void _togglePreview(int count) {
    if (count < 2) return;
    if (_playing) {
      _previewTimer?.cancel();
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    _previewTimer?.cancel();
    _previewTimer = Timer.periodic(const Duration(milliseconds: 650), (_) {
      if (!mounted) return;
      setState(() => _previewIndex = (_previewIndex + 1) % count);
    });
  }

  Future<void> _exportVideo(
    AutoMovieConfig config,
    StudioRangeSummary summary,
  ) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final included = config.includedFrames;
    if (included.length < 2) return;

    final weightLine =
        !widget.preferences.hideWeightTracking &&
            config.includeWeightOverlay &&
            summary.weights.isNotEmpty
        ? UnitConverter.formatWeightDelta(
            UnitConverter.summarizeWeightHistory(summary.weights)!.deltaGrams,
            widget.preferences.weightUnit,
            locale: locale,
          )
        : '';

    final frameSpecs = [
      for (final frame in included)
        <String, Object?>{
          'id': frame.photo.id,
          'label': config.includeDayCounters
              ? s.journeyDayOpenEnded(
                  summary.journey.dayNumberOn(frame.photo.takenAt),
                )
              : '',
          'subtitle': [
            if (config.includeDates && !widget.reports.privacy.hideDates)
              DateFormat.MMMd(locale).format(frame.photo.takenAt.toLocal()),
            if (weightLine.isNotEmpty) weightLine,
            if (config.lifeMovieMode && config.includeLifestyleHighlights)
              '${summary.totalLifestyleEntries}',
          ].join(' · '),
        },
    ];

    final artifact = await widget.reports.exportAutoMovie(
      isPro: widget.isPro,
      frameSpecs: frameSpecs,
      frameDurationMs: included.first.durationMs,
    );
    if (artifact == null || !mounted) return;
    await showSnaparaSheet<void>(
      context,
      title: config.lifeMovieMode ? s.showcaseLifeMovie : s.showcaseAutoMovie,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaStatus(
            '${(artifact.byteCount / 1024).toStringAsFixed(1)} KB · MP4 (${artifact.frameCount ?? included.length})',
            icon: Icons.check_circle_outline_rounded,
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              SnaparaAction(
                label: s.studioShareExport,
                icon: Icons.ios_share_rounded,
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await widget.reports.shareArtifact(artifact);
                },
              ),
              SnaparaAction(
                label: s.studioSaveToDevice,
                icon: Icons.save_alt_rounded,
                kind: SnaparaActionStyle.secondary,
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await widget.reports.saveArtifactToDevice(
                    artifact,
                    suggestedFileName: 'snapara_automovie.mp4',
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.reports, widget.capture]),
      builder: (context, _) {
        final summary = widget.reports.summary;
        final config = widget.reports.movieConfig;
        if (summary == null || config == null) {
          return SnaparaScaffold(
            content: SnaparaState(
              kind: SnaparaStateKind.empty,
              title: s.studioNeedTwoPhotosTitle,
              action: SnaparaAction(
                label: s.showcaseBack,
                onPressed: () {
                  if (context.canPop()) context.pop();
                },
              ),
            ),
          );
        }

        final included = config.includedFrames;
        final previewFrame = included.isEmpty
            ? null
            : included[_previewIndex % included.length];
        final aspect = switch (config.aspectRatio) {
          StudioAspectRatio.vertical9x16 => 9 / 16,
          StudioAspectRatio.feed4x5 => 4 / 5,
          StudioAspectRatio.wide16x9 => 16 / 9,
        };

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaTopBar(
                leading: BackButton(
                  onPressed: () {
                    if (context.canPop()) context.pop();
                  },
                ),
                trailing: widget.reports.exporting
                    ? SnaparaIconButton(
                        label: s.cancelAction,
                        icon: Icons.stop_rounded,
                        onPressed: widget.reports.cancelRender,
                      )
                    : null,
              ),
              SnaparaHeading(
                config.lifeMovieMode ? s.showcaseLifeMovie : s.showcaseAutoMovie,
                page: true,
              ),
              const SizedBox(height: SnaparaSpace.md),
              if (previewFrame != null)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ClipRRect(
                      borderRadius: SnaparaShape.surface,
                      child: AspectRatio(
                        aspectRatio: aspect,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            VaultPhotoThumbnail(
                              capture: previewFrame.photo,
                              controller: widget.capture,
                              semanticLabel: DomainLabels.capturePose(
                                s,
                                previewFrame.photo.pose,
                              ),
                            ),
                            if (config.safeZoneOverlay != SafeZoneOverlay.none)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _SafeZonePainter(
                                    context.palette.primary,
                                  ),
                                ),
                              ),
                            if (!widget.isPro)
                              PositionedDirectional(
                                bottom: 8,
                                end: 8,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: context.palette.surface.withValues(
                                      alpha: .72,
                                    ),
                                    borderRadius: SnaparaShape.control,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      s.studioWatermarkActiveLabel,
                                      style: context.metadata,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: SnaparaSpace.md),
              Wrap(
                spacing: SnaparaSpace.sm,
                runSpacing: SnaparaSpace.sm,
                children: [
                  SnaparaAction(
                    label: _playing ? s.cancelAction : s.labReview,
                    icon: _playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    kind: SnaparaActionStyle.secondary,
                    onPressed: () => _togglePreview(included.length),
                  ),
                  SnaparaAction(
                    label: s.studioExportVideo,
                    icon: Icons.movie_creation_outlined,
                    onPressed: included.length < 2 || widget.reports.exporting
                        ? null
                        : () => _exportVideo(config, summary),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              Text(
                '${included.length} · ~${(config.estimatedDurationMs / 1000).toStringAsFixed(1)}s · '
                '~${(config.estimatedBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                style: context.metadata,
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSegments<StudioStyle>(
                choices: {
                  StudioStyle.cinematic: s.studioStyleCinematic,
                  StudioStyle.social: s.studioStyleSocial,
                  StudioStyle.minimal: s.studioStyleMinimal,
                },
                value: config.style,
                onChanged: (next) => widget.reports.updateMovieConfig(
                  AutoMovieConfig(
                    title: config.title,
                    style: next,
                    aspectRatio: config.aspectRatio,
                    lifeMovieMode: config.lifeMovieMode,
                    includeIntroCard: config.includeIntroCard,
                    includeClosingComparison: config.includeClosingComparison,
                    includeDayCounters: config.includeDayCounters,
                    includeDates: config.includeDates,
                    includeWeightOverlay: config.includeWeightOverlay,
                    includeLifestyleHighlights:
                        config.includeLifestyleHighlights,
                    safeZoneOverlay: config.safeZoneOverlay,
                    frames: config.frames,
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSegments<StudioAspectRatio>(
                choices: const {
                  StudioAspectRatio.vertical9x16: '9:16',
                  StudioAspectRatio.feed4x5: '4:5',
                  StudioAspectRatio.wide16x9: '16:9',
                },
                value: config.aspectRatio,
                onChanged: (next) => widget.reports.updateMovieConfig(
                  AutoMovieConfig(
                    title: config.title,
                    style: config.style,
                    aspectRatio: next,
                    lifeMovieMode: config.lifeMovieMode,
                    includeIntroCard: config.includeIntroCard,
                    includeClosingComparison: config.includeClosingComparison,
                    includeDayCounters: config.includeDayCounters,
                    includeDates: config.includeDates,
                    includeWeightOverlay: config.includeWeightOverlay,
                    includeLifestyleHighlights:
                        config.includeLifestyleHighlights,
                    safeZoneOverlay: config.safeZoneOverlay,
                    frames: config.frames,
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSwitchRow(
                label: s.studioLifeMovieMode,
                value: config.lifeMovieMode,
                onChanged: (v) => widget.reports.updateMovieConfig(
                  AutoMovieConfig(
                    title: config.title,
                    style: config.style,
                    aspectRatio: config.aspectRatio,
                    lifeMovieMode: v,
                    includeIntroCard: config.includeIntroCard,
                    includeClosingComparison: config.includeClosingComparison,
                    includeDayCounters: config.includeDayCounters,
                    includeDates: config.includeDates,
                    includeWeightOverlay: config.includeWeightOverlay,
                    includeLifestyleHighlights:
                        v && summary.totalLifestyleEntries > 0,
                    safeZoneOverlay: config.safeZoneOverlay,
                    frames: config.frames,
                  ),
                ),
              ),
              SnaparaSwitchRow(
                label: s.studioSafeZonesLabel,
                value: config.safeZoneOverlay != SafeZoneOverlay.none,
                onChanged: (v) => widget.reports.updateMovieConfig(
                  AutoMovieConfig(
                    title: config.title,
                    style: config.style,
                    aspectRatio: config.aspectRatio,
                    lifeMovieMode: config.lifeMovieMode,
                    includeIntroCard: config.includeIntroCard,
                    includeClosingComparison: config.includeClosingComparison,
                    includeDayCounters: config.includeDayCounters,
                    includeDates: config.includeDates,
                    includeWeightOverlay: config.includeWeightOverlay,
                    includeLifestyleHighlights:
                        config.includeLifestyleHighlights,
                    safeZoneOverlay:
                        v ? SafeZoneOverlay.tiktok : SafeZoneOverlay.none,
                    frames: config.frames,
                  ),
                ),
              ),
              if (!widget.preferences.hideWeightTracking)
                SnaparaSwitchRow(
                  label: s.includeWeightOverlayLabel,
                  value: config.includeWeightOverlay,
                  onChanged: (v) => widget.reports.updateMovieConfig(
                    AutoMovieConfig(
                      title: config.title,
                      style: config.style,
                      aspectRatio: config.aspectRatio,
                      lifeMovieMode: config.lifeMovieMode,
                      includeIntroCard: config.includeIntroCard,
                      includeClosingComparison: config.includeClosingComparison,
                      includeDayCounters: config.includeDayCounters,
                      includeDates: config.includeDates,
                      includeWeightOverlay: v,
                      includeLifestyleHighlights:
                          config.includeLifestyleHighlights,
                      safeZoneOverlay: config.safeZoneOverlay,
                      frames: config.frames,
                    ),
                  ),
                ),
              const SizedBox(height: SnaparaSpace.lg),
              for (final (index, frame) in config.frames.indexed) ...[
                SnaparaSurface(
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: SnaparaShape.media,
                        child: SizedBox(
                          width: 48,
                          height: 64,
                          child: VaultPhotoThumbnail(
                            capture: frame.photo,
                            controller: widget.capture,
                            semanticLabel: DomainLabels.capturePose(
                              s,
                              frame.photo.pose,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.journeyDayOpenEnded(
                                summary.journey.dayNumberOn(
                                  frame.photo.takenAt,
                                ),
                              ),
                              style: context.readingText.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${DomainLabels.capturePose(s, frame.photo.pose)} · ${DateFormat.MMMd(locale).format(frame.photo.takenAt.toLocal())}',
                              style: context.metadata,
                            ),
                          ],
                        ),
                      ),
                      SnaparaIconButton(
                        label: s.showcaseSelect,
                        icon: frame.included
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        selected: frame.included,
                        onPressed: () =>
                            widget.reports.toggleFrameIncluded(frame.photo.id),
                      ),
                      if (index > 0)
                        SnaparaIconButton(
                          label: s.showcaseBack,
                          icon: Icons.arrow_upward_rounded,
                          onPressed: () =>
                              widget.reports.moveFrame(index, index - 1),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.sm),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SafeZonePainter extends CustomPainter {
  const _SafeZonePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .42)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * .08,
        size.height * .12,
        size.width * .84,
        size.height * .76,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SafeZonePainter oldDelegate) =>
      oldDelegate.color != color;
}
