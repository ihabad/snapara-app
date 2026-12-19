import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/domain/capture_media.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/domain/journey.dart';
import '../../reports/presentation/reports_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import '../domain/transformation_video.dart';
import 'transformation_video_controller.dart';

/// Screens 48–52 — Create Transformation Video, Timeline Editor (with Undo),
/// 0-Credit Sequential Preview, 500-Credit Confirmation, and Processing/Failure.
class CreateTransformationVideoPage extends StatefulWidget {
  const CreateTransformationVideoPage({
    required this.videos,
    required this.reports,
    required this.capture,
    required this.journey,
    required this.uid,
    required this.isPro,
    required this.onArchiveChanged,
    super.key,
  });

  final TransformationVideoController videos;
  final ReportsController reports;
  final ProductionCaptureController capture;
  final Journey journey;
  final String uid;
  final bool isPro;
  final VoidCallback onArchiveChanged;

  @override
  State<CreateTransformationVideoPage> createState() =>
      _CreateTransformationVideoPageState();
}

class _CreateTransformationVideoPageState
    extends State<CreateTransformationVideoPage> {
  final TextEditingController _titleController = TextEditingController();
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _seedInitialState();
    });
  }

  void _seedInitialState() {
    if (_seeded) return;
    _seeded = true;
    widget.videos.seedTimelineFromPhotos(widget.capture.captures);
    unawaited(widget.videos.refreshCredits(widget.uid));
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _openTimelineEditor(BuildContext context) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.videosTimelineEditorTitle,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => ListenableBuilder(
        listenable: Listenable.merge([widget.videos, widget.capture]),
        builder: (context, _) {
          final locale = Localizations.localeOf(context).toLanguageTag();
          final photos = widget.videos.timelinePhotos;
          final allJourneyPhotos = widget.capture.captures;
          final includedIds = {for (final p in photos) p.id};
          final replacementPool = [
            for (final p in allJourneyPhotos)
              if (!includedIds.contains(p.id)) p,
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.videosTimelineEditorSubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.md),
              Wrap(
                spacing: SnaparaSpace.sm,
                runSpacing: SnaparaSpace.sm,
                children: [
                  SnaparaAction(
                    label: s.videosTimelineUndoAction,
                    icon: Icons.undo_rounded,
                    kind: SnaparaActionStyle.secondary,
                    onPressed: widget.videos.canUndo
                        ? widget.videos.undoTimelineEdit
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              if (photos.isEmpty)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.showcaseNoPhotos,
                )
              else
                for (final photo in photos) ...[
                  SnaparaSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: SnaparaShape.media,
                              child: SizedBox(
                                width: 56,
                                height: 74,
                                child: VaultPhotoThumbnail(
                                  capture: photo,
                                  controller: widget.capture,
                                  semanticLabel: DomainLabels.capturePose(
                                    s,
                                    photo.pose,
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
                                    DateFormat.yMMMd(
                                      locale,
                                    ).format(photo.takenAt.toLocal()),
                                    style: context.readingText.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DomainLabels.capturePose(s, photo.pose),
                                    style: context.metadata,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaSpace.sm),
                        Wrap(
                          spacing: SnaparaSpace.xs,
                          runSpacing: SnaparaSpace.xs,
                          children: [
                            SnaparaAction(
                              label: s.videosTimelineRemoveFromVideo,
                              icon: Icons.remove_circle_outline_rounded,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () =>
                                  widget.videos.removePhotoFromTimeline(photo.id),
                            ),
                            if (replacementPool.isNotEmpty)
                              SnaparaAction(
                                label: s.videosTimelineReplacePhoto,
                                icon: Icons.swap_horiz_rounded,
                                kind: SnaparaActionStyle.secondary,
                                onPressed: () => _pickReplacement(
                                  context,
                                  oldPhotoId: photo.id,
                                  pool: replacementPool,
                                ),
                              ),
                            SnaparaAction(
                              label: s.videosTimelineDeleteOriginal,
                              icon: Icons.delete_forever_outlined,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () =>
                                  _confirmPermanentDelete(context, photo),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.sm),
                ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickReplacement(
    BuildContext context, {
    required String oldPhotoId,
    required List<CapturedPhoto> pool,
  }) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final chosen = await showSnaparaSheet<CapturedPhoto>(
      context,
      title: s.videosTimelineChooseReplacement,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final candidate in pool) ...[
            SnaparaSurface(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: SnaparaSpace.sm,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(candidate),
                  borderRadius: SnaparaShape.card,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: SnaparaShape.media,
                        child: SizedBox(
                          width: 48,
                          height: 64,
                          child: VaultPhotoThumbnail(
                            capture: candidate,
                            controller: widget.capture,
                            semanticLabel: DateFormat.yMMMd(
                              locale,
                            ).format(candidate.takenAt.toLocal()),
                          ),
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat.yMMMd(
                                locale,
                              ).format(candidate.takenAt.toLocal()),
                              style: context.readingText.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              DomainLabels.capturePose(s, candidate.pose),
                              style: context.metadata,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.xs),
          ],
        ],
      ),
    );
    if (chosen != null) {
      widget.videos.replaceTimelinePhoto(oldPhotoId, chosen);
    }
  }

  Future<void> _confirmPermanentDelete(
    BuildContext context,
    CapturedPhoto photo,
  ) async {
    final s = AppLocalizations.of(context);
    final confirmed = await confirmSnaparaAction(
      context,
      title: s.deleteForeverConfirmTitle,
      confirm: s.deleteForeverAction,
      cancel: s.cancelAction,
    );
    if (!confirmed || !context.mounted) return;
    final deleted = await widget.capture.permanentlyDelete(photo.id);
    if (deleted) {
      widget.videos.removePhotoFromTimeline(photo.id);
      widget.onArchiveChanged();
    }
  }

  Future<void> _openSequentialPreview(BuildContext context) async {
    final s = AppLocalizations.of(context);
    final photos = widget.videos.timelinePhotos;
    if (photos.length < 2) return;
    await showSnaparaSheet<void>(
      context,
      title: s.videosPreviewTitle,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => _SequentialPreviewContent(
        photos: photos,
        durationSeconds: widget.videos.durationSeconds,
        capture: widget.capture,
      ),
    );
  }

  Future<void> _openCreditConfirmation(BuildContext context) async {
    final s = AppLocalizations.of(context);
    var packPendingMessage = false;

    final shouldCreate = await showSnaparaSheet<bool>(
      context,
      title: s.videosConfirmTitle,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => ListenableBuilder(
          listenable: widget.videos,
          builder: (context, _) {
            final available = widget.videos.availableCredits;
            final hasEnough = widget.videos.hasEnoughCredits;
            final remaining = available - kTransformationVideoCostCredits;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MetricRow(
                        label: s.videosConfirmCostLabel,
                        value: s.videosConfirmCostValue,
                      ),
                      const SizedBox(height: SnaparaSpace.sm),
                      _MetricRow(
                        label: s.videosConfirmBalanceLabel,
                        value: s.videosConfirmBalanceValue(available),
                      ),
                      if (hasEnough) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        _MetricRow(
                          label: s.videosConfirmRemainingLabel,
                          value: s.videosConfirmBalanceValue(remaining),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                if (hasEnough)
                  SnaparaAction(
                    label: s.videosConfirmButton,
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                  )
                else ...[
                  SnaparaSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.videosInsufficientTitle,
                          style: context.readingText.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: SnaparaSpace.xs),
                        Text(
                          s.videosInsufficientBody,
                          style: context.secondaryText,
                        ),
                        if (packPendingMessage) ...[
                          const SizedBox(height: SnaparaSpace.sm),
                          SnaparaStatus(
                            s.videosPackPendingNotice,
                            icon: Icons.info_outline_rounded,
                          ),
                        ],
                        const SizedBox(height: SnaparaSpace.md),
                        Wrap(
                          spacing: SnaparaSpace.sm,
                          runSpacing: SnaparaSpace.sm,
                          children: [
                            SnaparaAction(
                              label: s.videosBuyCreditPackAction,
                              icon: Icons.bolt_rounded,
                              onPressed: widget.videos.purchasingPack
                                  ? null
                                  : () async {
                                      final result = await widget.videos
                                          .purchaseCreditPack500(widget.uid);
                                      if (!context.mounted) return;
                                      if (result.status ==
                                              CreditPackPurchaseStatus
                                                  .pendingStoreDeployment ||
                                          result.status ==
                                              CreditPackPurchaseStatus
                                                  .unavailable) {
                                        setSheetState(
                                          () => packPendingMessage = true,
                                        );
                                      }
                                    },
                            ),
                            SnaparaAction(
                              label: s.videosManageSubscriptionAction,
                              icon: Icons.workspace_premium_outlined,
                              kind: SnaparaActionStyle.secondary,
                              onPressed: () {
                                Navigator.of(sheetContext).pop(false);
                                context.push('/profile/plan-billing');
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );

    if (shouldCreate == true && context.mounted) {
      await _startVideoCreation(context);
    }
  }

  Future<void> _startVideoCreation(BuildContext context) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final timeline = widget.videos.timelinePhotos;
    if (timeline.length < 2) return;

    final frameSpecs = [
      for (final photo in timeline)
        <String, Object?>{
          'id': photo.id,
          'label': s.journeyDayOpenEnded(
            widget.journey.dayNumberOn(photo.takenAt),
          ),
          'subtitle': DateFormat.MMMd(locale).format(photo.takenAt.toLocal()),
        },
    ];

    final artifact = await widget.videos.createVideo(
      uid: widget.uid,
      title: _titleController.text.trim().isEmpty
          ? widget.journey.title
          : _titleController.text.trim(),
      isPro: widget.isPro,
      reports: widget.reports,
      frameSpecs: frameSpecs,
    );
    if (!context.mounted) return;
    if (artifact != null) {
      widget.onArchiveChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.videosCreatedSuccessNotice)),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/journey/videos');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.videos, widget.capture]),
      builder: (context, _) {
        final timeline = widget.videos.timelinePhotos;
        final stage = widget.videos.stage;

        if (stage == VideoCreationStage.processing) {
          return SnaparaScaffold(
            dock: const SnaparaTabDock(selectedTab: SnaparaTab.journey),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaTopBar(title: s.videosCreateTitle),
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.videosProcessingTitle,
                  message: s.videosProcessingBody,
                ),
              ],
            ),
          );
        }

        if (stage == VideoCreationStage.failed) {
          return SnaparaScaffold(
            dock: const SnaparaTabDock(selectedTab: SnaparaTab.journey),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      widget.videos.resetStage();
                      if (context.canPop()) context.pop();
                    },
                  ),
                  title: s.videosCreateTitle,
                ),
                SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.videosFailedTitle,
                  message: widget.videos.lastFailureRefunded
                      ? s.videosFailedRefundedBody
                      : s.workspaceErrorBody,
                  action: SnaparaAction(
                    label: s.showcaseBack,
                    onPressed: widget.videos.resetStage,
                  ),
                ),
              ],
            ),
          );
        }

        final coverPhoto = timeline.isNotEmpty ? timeline.last : null;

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
                title: s.videosCreateTitle,
              ),
              if (widget.capture.captures.length < 2)
                SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: s.studioNeedTwoPhotosTitle,
                  message: s.studioNeedTwoPhotosBody,
                  action: SnaparaAction(
                    label: s.showcaseBack,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(SnaparaTab.journey.path);
                      }
                    },
                  ),
                )
              else ...[
                if (coverPhoto != null) ...[
                  ClipRRect(
                    borderRadius: SnaparaShape.card,
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VaultPhotoThumbnail(
                            capture: coverPhoto,
                            controller: widget.capture,
                            semanticLabel: s.videosCreateTitle,
                          ),
                          PositionedDirectional(
                            bottom: SnaparaSpace.sm,
                            start: SnaparaSpace.sm,
                            end: SnaparaSpace.sm,
                            child: Wrap(
                              spacing: SnaparaSpace.xs,
                              runSpacing: SnaparaSpace.xs,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.72),
                                    borderRadius: SnaparaShape.pill,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      s.videosTimelinePhotosCount(
                                        timeline.length,
                                      ),
                                      style: context.metadata.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppTheme.brandAccent,
                                    borderRadius: SnaparaShape.pill,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      s.videosDurationMaxBadge(
                                        widget.videos.durationSeconds,
                                      ),
                                      style: context.metadata.copyWith(
                                        color: AppTheme.pureBlack,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.lg),
                ],
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: s.videosTitleFieldLabel,
                    hintText: s.videosTitleFieldHint,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                Text(
                  s.videosDurationLabel,
                  style: context.readingText.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaSegments<int>(
                  choices: {
                    for (final sec in kTransformationVideoDurations)
                      sec: '${sec}s',
                  },
                  value: widget.videos.durationSeconds,
                  onChanged: widget.videos.setDurationSeconds,
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.videosTimelinePhotosCount(timeline.length),
                        style: context.readingText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (timeline.isNotEmpty) ...[
                        const SizedBox(height: SnaparaSpace.xs),
                        Text(
                          '${DateFormat.yMMMd(locale).format(timeline.first.takenAt.toLocal())} — ${DateFormat.yMMMd(locale).format(timeline.last.takenAt.toLocal())}',
                          style: context.metadata,
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.md),
                      Wrap(
                        spacing: SnaparaSpace.sm,
                        runSpacing: SnaparaSpace.sm,
                        children: [
                          SnaparaAction(
                            label: s.videosEditTimelineAction,
                            icon: Icons.tune_rounded,
                            kind: SnaparaActionStyle.secondary,
                            onPressed: () => _openTimelineEditor(context),
                          ),
                          SnaparaAction(
                            label: s.videosPreviewAction,
                            icon: Icons.play_circle_outline_rounded,
                            kind: SnaparaActionStyle.secondary,
                            onPressed: timeline.length >= 2
                                ? () => _openSequentialPreview(context)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.xs),
                      Text(
                        s.videosPreviewZeroCreditsBadge,
                        style: context.metadata,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.xl),
                SnaparaAction(
                  label: s.videosCreateConfirmAction,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: timeline.length >= 2
                      ? () => _openCreditConfirmation(context)
                      : null,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SequentialPreviewContent extends StatefulWidget {
  const _SequentialPreviewContent({
    required this.photos,
    required this.durationSeconds,
    required this.capture,
  });

  final List<CapturedPhoto> photos;
  final int durationSeconds;
  final ProductionCaptureController capture;

  @override
  State<_SequentialPreviewContent> createState() =>
      _SequentialPreviewContentState();
}

class _SequentialPreviewContentState extends State<_SequentialPreviewContent> {
  Timer? _timer;
  int _index = 0;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    final count = widget.photos.length;
    if (count < 2) return;
    final perFrameMs = ((widget.durationSeconds.clamp(15, 60) * 1000) / count)
        .round()
        .clamp(350, 1500);
    _timer = Timer.periodic(Duration(milliseconds: perFrameMs), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % count);
    });
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
    } else {
      setState(() => _playing = true);
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final photo = widget.photos[_index % widget.photos.length];
    final dateText = DateFormat.yMMMd(locale).format(photo.takenAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: SnaparaSpace.xs,
          runSpacing: SnaparaSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.brandAccent,
                borderRadius: SnaparaShape.pill,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  s.videosPreviewZeroCreditsBadge,
                  style: context.metadata.copyWith(
                    color: AppTheme.pureBlack,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Text(
              s.videosDurationMaxBadge(widget.durationSeconds.clamp(1, 60)),
              style: context.metadata,
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Text(s.videosPreviewZeroCreditsNote, style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.md),
        ClipRRect(
          borderRadius: SnaparaShape.card,
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                VaultPhotoThumbnail(
                  capture: photo,
                  controller: widget.capture,
                  semanticLabel: dateText,
                ),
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
                        '$dateText · ${_index + 1}/${widget.photos.length}',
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
        if (widget.photos.length > 1)
          Slider(
            value: _index.toDouble(),
            min: 0,
            max: (widget.photos.length - 1).toDouble(),
            divisions: widget.photos.length - 1,
            onChanged: (value) {
              setState(() => _index = value.round());
            },
          ),
        SnaparaAction(
          label: _playing ? s.videosPauseAction : s.videosPlayAction,
          icon: _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          kind: SnaparaActionStyle.secondary,
          onPressed: _togglePlay,
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (context.expandedText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.secondaryText),
          const SizedBox(height: 2),
          Text(
            value,
            style: context.readingText.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: Text(label, style: context.secondaryText)),
        const SizedBox(width: SnaparaSpace.sm),
        Text(
          value,
          style: context.readingText.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
