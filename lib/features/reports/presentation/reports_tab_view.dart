import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/domain/capture_media.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../progress/domain/unit_converter.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/studio_models.dart';
import 'reports_controller.dart';

class ReportsTabView extends StatefulWidget {
  const ReportsTabView({
    required this.journeys,
    required this.capture,
    required this.reports,
    required this.preferences,
    required this.isPro,
    this.onSyncAll,
    super.key,
  });

  final JourneyController journeys;
  final ProductionCaptureController capture;
  final ReportsController reports;
  final PreferencesController preferences;
  final bool isPro;
  final VoidCallback? onSyncAll;

  @override
  State<ReportsTabView> createState() => _ReportsTabViewState();
}

class _ReportsTabViewState extends State<ReportsTabView> {
  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final current = widget.reports.effectiveDateWindow();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: current.$1.toLocal(),
        end: current.$2.toLocal(),
      ),
    );
    if (picked == null || !mounted) return;
    await widget.reports.setRangePreset(
      ReportRangePreset.custom,
      includeWeight: !widget.preferences.hideWeightTracking,
      customStart: picked.start.toUtc(),
      customEnd: DateTime(
        picked.end.year,
        picked.end.month,
        picked.end.day,
        23,
        59,
        59,
      ).toUtc(),
    );
  }

  Future<void> _showExportOutcomeSheet(
    BuildContext context,
    GeneratedExportArtifact artifact,
    String suggestedName,
  ) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: suggestedName,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaStatus(
            '${(artifact.byteCount / 1024).toStringAsFixed(1)} KB · ${artifact.mimeType}',
            icon: Icons.check_circle_outline_rounded,
          ),
          if (!widget.isPro) ...[
            const SizedBox(height: SnaparaSpace.sm),
            Text(s.studioWatermarkFreeNotice, style: sheetContext.secondaryText),
          ],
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
                    suggestedFileName: suggestedName,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportAutoMovieDirect(StudioRangeSummary summary) async {
    final config = widget.reports.movieConfig;
    final includedPhotos = config != null && config.includedFrames.length >= 2
        ? config.includedFrames.map((f) => f.photo).toList(growable: false)
        : summary.photos;
    if (includedPhotos.length < 2) return;

    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final includeWeight =
        !widget.preferences.hideWeightTracking &&
        !widget.reports.privacy.hideWeight &&
        summary.weights.isNotEmpty;
    final weightLine = includeWeight
        ? UnitConverter.formatWeightDelta(
            UnitConverter.summarizeWeightHistory(summary.weights)!.deltaGrams,
            widget.preferences.weightUnit,
            locale: locale,
          )
        : '';

    final frameSpecs = [
      for (final photo in includedPhotos)
        <String, Object?>{
          'id': photo.id,
          'label': s.journeyDayOpenEnded(
            summary.journey.dayNumberOn(photo.takenAt),
          ),
          'subtitle': [
            if (!widget.reports.privacy.hideDates)
              DateFormat.MMMd(locale).format(photo.takenAt.toLocal()),
            if (weightLine.isNotEmpty) weightLine,
          ].join(' · '),
        },
    ];

    final style = config?.style ?? StudioStyle.cinematic;
    final durationMs = switch (style) {
      StudioStyle.cinematic => 850,
      StudioStyle.social => 550,
      StudioStyle.minimal => 700,
    };

    final artifact = await widget.reports.exportAutoMovie(
      isPro: widget.isPro,
      frameSpecs: frameSpecs,
      frameDurationMs: durationMs,
    );
    if (artifact == null || !mounted) return;
    await _showExportOutcomeSheet(
      context,
      artifact,
      'snapara_automovie_${summary.journey.title.replaceAll(' ', '_')}.mp4',
    );
  }

  Future<void> _exportPdf(StudioRangeSummary summary) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final photos = summary.photos;
    final before = photos.isEmpty ? null : photos.first;
    final after = photos.length < 2 ? null : photos.last;
    final window = widget.reports.effectiveDateWindow();
    final rangeLabel =
        '${DateFormat.yMMMd(locale).format(window.$1.toLocal())} – ${DateFormat.yMMMd(locale).format(window.$2.toLocal())}';
    final weightHidden = widget.preferences.hideWeightTracking;
    final weightUnit = widget.preferences.weightUnit;
    final lengthUnit = widget.preferences.lengthUnit;
    final heightMm = summary.profileSettings.heightMillimeters;
    final lines = <String>[
      s.journeyStatsDaysAndPhotos(summary.activeDays, photos.length),
      if (!weightHidden && summary.weights.isNotEmpty) ...() {
        final wSum = UnitConverter.summarizeWeightHistory(summary.weights)!;
        return [
          '${s.summaryStartLabel}: ${UnitConverter.formatWeight(wSum.startGrams, weightUnit, locale: locale)} · '
              '${s.summaryLatestLabel}: ${UnitConverter.formatWeight(wSum.latestGrams, weightUnit, locale: locale)} · '
              '${s.summaryChangeLabel}: ${UnitConverter.formatWeightDelta(wSum.deltaGrams, weightUnit, locale: locale)}',
        ];
      }(),
      if (heightMm != null)
        '${s.heightSectionTitle}: ${UnitConverter.formatLength(heightMm, lengthUnit, locale: locale)}',
      if (summary.measurements.isNotEmpty)
        '${s.measurementsTitle}: ${summary.measurements.length}',
    ];

    final artifact = await widget.reports.exportPdfReport(
      isPro: widget.isPro,
      title: summary.journey.title,
      rangeLabel: widget.reports.privacy.hideDates ? '' : rangeLabel,
      statsSummary: s.journeyStatsDaysAndPhotos(
        summary.activeDays,
        photos.length,
      ),
      disclaimer: s.weightMedicalDisclaimer,
      beforePhotoId: before?.id,
      afterPhotoId: after?.id,
      beforeCaption: before == null
          ? ''
          : (widget.reports.privacy.hideDates
                ? s.journeyDayOpenEnded(
                    summary.journey.dayNumberOn(before.takenAt),
                  )
                : DateFormat.yMMMd(locale).format(before.takenAt.toLocal())),
      afterCaption: after == null
          ? ''
          : (widget.reports.privacy.hideDates
                ? s.journeyDayOpenEnded(
                    summary.journey.dayNumberOn(after.takenAt),
                  )
                : DateFormat.yMMMd(locale).format(after.takenAt.toLocal())),
      detailLines: lines,
    );
    if (artifact != null && mounted) {
      await _showExportOutcomeSheet(
        context,
        artifact,
        'snapara_report_${summary.journey.title.replaceAll(' ', '_')}.pdf',
      );
    }
    assert(lengthUnit.name.isNotEmpty);
  }

  Future<void> _exportShareCard(StudioRangeSummary summary) async {
    if (summary.photos.length < 2) return;
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final before = summary.photos.first;
    final after = summary.photos.last;
    final hideDates = widget.reports.privacy.hideDates;
    final includeWeight =
        !widget.preferences.hideWeightTracking &&
        !widget.reports.privacy.hideWeight &&
        summary.weights.isNotEmpty;

    String? weightLine;
    if (includeWeight) {
      final wSum = UnitConverter.summarizeWeightHistory(summary.weights)!;
      weightLine = UnitConverter.formatWeightDelta(
        wSum.deltaGrams,
        widget.preferences.weightUnit,
        locale: locale,
      );
    }

    final artifact = await widget.reports.exportShareCard(
      isPro: widget.isPro,
      title: summary.journey.title,
      beforePhotoId: before.id,
      afterPhotoId: after.id,
      beforeLabel: hideDates
          ? s.journeyDayOpenEnded(summary.journey.dayNumberOn(before.takenAt))
          : '${s.journeyDayOpenEnded(summary.journey.dayNumberOn(before.takenAt))} · ${DateFormat.MMMd(locale).format(before.takenAt.toLocal())}',
      afterLabel: hideDates
          ? s.journeyDayOpenEnded(summary.journey.dayNumberOn(after.takenAt))
          : '${s.journeyDayOpenEnded(summary.journey.dayNumberOn(after.takenAt))} · ${DateFormat.MMMd(locale).format(after.takenAt.toLocal())}',
      summaryLine: weightLine,
    );
    if (artifact != null && mounted) {
      await _showExportOutcomeSheet(context, artifact, 'snapara_card.png');
    }
  }

  Future<void> _copyCoachCheckIn(StudioRangeSummary summary) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final buf = StringBuffer()
      ..writeln(
        widget.reports.privacy.hideIdentity
            ? s.showcaseCoach
            : '${summary.journey.title} · ${s.showcaseCoach}',
      )
      ..writeln(
        s.journeyStatsDaysAndPhotos(summary.activeDays, summary.photos.length),
      );
    if (!widget.preferences.hideWeightTracking &&
        !widget.reports.privacy.hideWeight &&
        summary.weights.isNotEmpty) {
      final wSum = UnitConverter.summarizeWeightHistory(summary.weights)!;
      buf.writeln(
        '${s.summaryChangeLabel}: ${UnitConverter.formatWeightDelta(wSum.deltaGrams, widget.preferences.weightUnit, locale: locale)}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buf.toString().trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.coachCheckInSummaryCopied)));
  }

  Future<void> _openPrivacyAndBmiSheet(StudioRangeSummary summary) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.facePrivacyTitle,
      closeLabel: s.showcaseClose,
      builder: (_) => _PrivacyAndBmiSheet(
        reports: widget.reports,
        preferences: widget.preferences,
        summary: summary,
      ),
    );
  }

  String _faceMaskShortLabel(AppLocalizations s, FacePrivacyMode mode) =>
      switch (mode) {
        FacePrivacyMode.none => s.reportsFaceMaskShortNone,
        FacePrivacyMode.blur => s.reportsFaceMaskShortBlur,
        FacePrivacyMode.pixelate => s.reportsFaceMaskShortPixelate,
        FacePrivacyMode.mask => s.reportsFaceMaskShortMask,
      };

  void _selectStyle(StudioStyle nextStyle) {
    final cfg = widget.reports.movieConfig;
    if (cfg == null) return;
    widget.reports.updateMovieConfig(
      AutoMovieConfig(
        title: cfg.title,
        style: nextStyle,
        aspectRatio: cfg.aspectRatio,
        lifeMovieMode: cfg.lifeMovieMode,
        includeIntroCard: cfg.includeIntroCard,
        includeClosingComparison: cfg.includeClosingComparison,
        includeDayCounters: cfg.includeDayCounters,
        includeDates: cfg.includeDates,
        includeWeightOverlay: cfg.includeWeightOverlay,
        includeLifestyleHighlights: cfg.includeLifestyleHighlights,
        safeZoneOverlay: cfg.safeZoneOverlay,
        frames: cfg.frames,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.journeys,
        widget.reports,
        widget.preferences,
        widget.capture,
      ]),
      builder: (context, _) {
        final activeJourney = widget.journeys.activeJourney;
        if (activeJourney == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseReports, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.startFirstJourneyTitle,
                message: s.startFirstJourneyBody,
                action: SnaparaAction(
                  label: s.journeyStartAction,
                  icon: Icons.add_rounded,
                  onPressed: () async {
                    await showJourneyEditorSheet(
                      context,
                      controller: widget.journeys,
                      isPro: widget.isPro,
                      preferences: widget.preferences,
                    );
                    widget.onSyncAll?.call();
                  },
                ),
              ),
            ],
          );
        }

        if (widget.reports.loading && widget.reports.summary == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseReports, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.loading,
                title: s.workspaceLoading,
              ),
            ],
          );
        }

        final summary = widget.reports.summary;
        if (summary == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.showcaseReports, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.error,
                title: s.reportsEmptyTitle,
                message: s.reportsEmptyBody,
                action: SnaparaAction(
                  label: s.labRetry,
                  onPressed: () => widget.reports.load(
                    journeyId: activeJourney.id,
                    includeWeight: !widget.preferences.hideWeightTracking,
                    journeyStart: activeJourney.startedAt,
                  ),
                ),
              ),
            ],
          );
        }

        final photos = summary.photos;
        final hideWeight = widget.preferences.hideWeightTracking;
        final weightSummary = hideWeight
            ? null
            : UnitConverter.summarizeWeightHistory(summary.weights);
        final heightMm = summary.profileSettings.heightMillimeters;
        final activeStyle =
            widget.reports.movieConfig?.style ?? StudioStyle.cinematic;

        final rangeItems = <(ReportRangePreset, String)>[
          (ReportRangePreset.last7Days, s.reportsRange7d),
          (ReportRangePreset.last30Days, s.reportsRange30d),
          (ReportRangePreset.last90Days, s.reportsRange90d),
          (ReportRangePreset.sinceStart, s.reportsRangeAll),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveSectionHeader(
              title: SnaparaHeading(s.reportsAndStudioHeading, page: true),
              action: SnaparaIconButton(
                label: s.studioRangeCustom,
                icon: Icons.date_range_outlined,
                selected: widget.reports.preset == ReportRangePreset.custom,
                onPressed: _pickCustomRange,
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            _ReportRangeBar(
              items: rangeItems,
              selected: widget.reports.preset,
              onSelect: (preset) => widget.reports.setRangePreset(
                preset,
                includeWeight: !hideWeight,
              ),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Wrap(
              spacing: SnaparaSpace.xs,
              runSpacing: SnaparaSpace.xs,
              children: [
                _FilterChipPill(
                  label: s.compareAllPoses,
                  selected: widget.reports.poseTrack == null,
                  onTap: () => widget.reports.setPoseTrack(
                    null,
                    includeWeight: !hideWeight,
                  ),
                ),
                for (final pose in CapturePose.values)
                  _FilterChipPill(
                    label: DomainLabels.capturePose(s, pose),
                    selected: widget.reports.poseTrack == pose,
                    onTap: () => widget.reports.setPoseTrack(
                      pose,
                      includeWeight: !hideWeight,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(summary.journey.title, style: context.sectionTitle),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(
                    s.journeyStatsDaysAndPhotos(
                      summary.activeDays,
                      photos.length,
                    ),
                    style: context.secondaryText,
                  ),
                  if (weightSummary != null) ...[
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      '${s.summaryChangeLabel}: ${UnitConverter.formatWeightDelta(weightSummary.deltaGrams, widget.preferences.weightUnit, locale: locale)}',
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (heightMm != null) ...[
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      '${s.heightSectionTitle}: ${UnitConverter.formatLength(heightMm, widget.preferences.lengthUnit, locale: locale)}',
                      style: context.secondaryText,
                    ),
                  ],
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(s.weightMedicalDisclaimer, style: context.metadata),
                ],
              ),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            if (photos.length < 2)
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.studioNeedTwoPhotosTitle,
                message: s.studioNeedTwoPhotosBody,
              )
            else ...[
              // Card 1: AutoMovie Studio Card
              _ReportsBorderCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResponsiveSectionHeader(
                      title: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.videocam_outlined,
                            size: 20,
                            color: context.palette.onSurfaceVariant,
                          ),
                          const SizedBox(width: SnaparaSpace.sm),
                          Flexible(
                            child: SnaparaHeading(s.showcaseAutoMovie),
                          ),
                        ],
                      ),
                      action: SnaparaAction(
                        label: s.studioCreateAutoMovie,
                        icon: Icons.tune_rounded,
                        kind: SnaparaActionStyle.plain,
                        onPressed: widget.reports.exporting
                            ? null
                            : () => context.push('/reports/studio'),
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    Wrap(
                      spacing: SnaparaSpace.xs + 2,
                      runSpacing: SnaparaSpace.xs + 2,
                      children: [
                        for (final (style, label) in [
                          (StudioStyle.cinematic, s.reportsStyleCinematicChip),
                          (StudioStyle.social, s.reportsStyleRevealChip),
                          (StudioStyle.minimal, s.reportsStyleMinimalChip),
                        ])
                          _StyleChoicePill(
                            label: label,
                            selected: activeStyle == style,
                            onTap: () => _selectStyle(style),
                          ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    _FilmstripPreviewTile(
                      photos: photos,
                      capture: widget.capture,
                      semanticLabel: s.studioCreateAutoMovie,
                      onTap: widget.reports.exporting
                          ? null
                          : () => context.push('/reports/studio'),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.reportsExportMp4Button,
                      icon: Icons.ios_share_rounded,
                      onPressed: widget.reports.exporting
                          ? null
                          : () => _exportAutoMovieDirect(summary),
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      '${s.reportsStylePrefix} ${switch (activeStyle) {
                        StudioStyle.cinematic => s.reportsStyleCinematicChip,
                        StudioStyle.social => s.reportsStyleRevealChip,
                        StudioStyle.minimal => s.reportsStyleMinimalChip,
                      }}',
                      style: context.metadata.copyWith(
                        color: context.palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Card 2: PDF Report Card
              _ReportsBorderCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 20,
                          color: context.palette.onSurfaceVariant,
                        ),
                        const SizedBox(width: SnaparaSpace.sm),
                        Expanded(
                          child: SnaparaHeading(s.reportsPdfCardTitle),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.reportsPdfCardSubtitle,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    _LimeOutlinedActionButton(
                      label: s.reportsCreatePdfButton,
                      onPressed: widget.reports.exporting
                          ? null
                          : () => _exportPdf(summary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),

              // Card 3: Share Card
              _ReportsBorderCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.compare_outlined,
                          size: 20,
                          color: context.palette.onSurfaceVariant,
                        ),
                        const SizedBox(width: SnaparaSpace.sm),
                        Expanded(
                          child: SnaparaHeading(s.reportsShareCardTitle),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Wrap(
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          button: true,
                          child: InkWell(
                            onTap: () => _openPrivacyAndBmiSheet(summary),
                            borderRadius: SnaparaShape.control,
                            splashFactory: NoSplash.splashFactory,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: SnaparaSpace.minTarget,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SnaparaSpace.xs,
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    s.reportsFaceMaskPrefix,
                                    style: context.secondaryText.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainerLowest,
                            borderRadius: SnaparaShape.control,
                            border: Border.all(
                              color: context.palette.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Wrap(
                              spacing: 2,
                              runSpacing: 2,
                              children: [
                                for (final mode in FacePrivacyMode.values)
                                  _StyleChoicePill(
                                    label: _faceMaskShortLabel(s, mode),
                                    selected:
                                        widget.reports.privacy.facePrivacyMode ==
                                        mode,
                                    onTap: () {
                                      widget.reports.updatePrivacy(
                                        widget.reports.privacy.copyWith(
                                          facePrivacyMode: mode,
                                        ),
                                      );
                                      widget.preferences
                                          .setExportPrivacyDefaults(
                                            facePrivacyMode: mode,
                                            hideIdentityOnExport: widget
                                                .preferences
                                                .hideIdentityOnExport,
                                            hideDatesOnExport: widget
                                                .preferences
                                                .hideDatesOnExport,
                                          );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    _LimeOutlinedActionButton(
                      label: s.reportsGenerateShareCardButton,
                      onPressed: widget.reports.exporting
                          ? null
                          : () => _exportShareCard(summary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.shield_outlined,
                    title: s.facePrivacyTitle,
                    onTap: () => _openPrivacyAndBmiSheet(summary),
                  ),
                  SnaparaRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: s.showcaseCoach,
                    onTap: () => _copyCoachCheckIn(summary),
                  ),
                ],
              ),
            ],
            if (!widget.isPro) ...[
              const SizedBox(height: SnaparaSpace.md),
              SnaparaStatus(
                s.reportsTierFooter,
                icon: Icons.info_outline_rounded,
              ),
            ],
            if (widget.reports.savedProjects.isNotEmpty) ...[
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.showcaseSaved),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaGroup(
                rows: [
                  for (final project in widget.reports.savedProjects)
                    SnaparaRow(
                      icon: switch (project.kind) {
                        StudioProjectKind.automovie ||
                        StudioProjectKind.lifemovie => Icons.movie_outlined,
                        StudioProjectKind.report => Icons.description_outlined,
                        StudioProjectKind.shareCard => Icons.image_outlined,
                      },
                      title: project.title,
                      subtitle:
                          '${project.status.storageKey} · ${DateFormat.yMMMd(locale).format(project.updatedAt.toLocal())}',
                      onTap: () => context.push('/reports/studio'),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReportsBorderCard extends StatelessWidget {
  const _ReportsBorderCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLow,
      borderRadius: SnaparaShape.surface,
      border: Border.all(
        color: context.palette.outlineVariant.withValues(alpha: 0.65),
      ),
    ),
    child: Padding(padding: const EdgeInsets.all(SnaparaSpace.lg), child: child),
  );
}

class _ReportRangeBar extends StatelessWidget {
  const _ReportRangeBar({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<(ReportRangePreset, String)> items;
  final ReportRangePreset selected;
  final ValueChanged<ReportRangePreset> onSelect;

  @override
  Widget build(BuildContext context) {
    if (context.expandedText) {
      return Wrap(
        spacing: SnaparaSpace.xs,
        runSpacing: SnaparaSpace.xs,
        children: [
          for (final (preset, label) in items)
            _StyleChoicePill(
              label: label,
              selected: selected == preset,
              onTap: () => onSelect(preset),
            ),
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: context.palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final (preset, label) in items)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: selected == preset,
                  child: Material(
                    color: selected == preset
                        ? context.palette.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(preset),
                      splashFactory: NoSplash.splashFactory,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: SnaparaSpace.minTarget,
                          minWidth: SnaparaSpace.minTarget,
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: context.secondaryText.copyWith(
                              color: selected == preset
                                  ? context.palette.onPrimary
                                  : context.palette.onSurfaceVariant,
                              fontWeight: selected == preset
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StyleChoicePill extends StatelessWidget {
  const _StyleChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected
          ? context.palette.primary
          : context.palette.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SnaparaSpace.minTarget,
            minWidth: SnaparaSpace.minTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.md + 2,
              vertical: SnaparaSpace.xs,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.secondaryText.copyWith(
                  color: selected
                      ? context.palette.onPrimary
                      : context.palette.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected
          ? context.palette.surfaceContainerHighest
          : context.palette.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected
              ? context.accentInk
              : context.palette.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.metadata.copyWith(
                  color: selected
                      ? context.palette.onSurface
                      : context.palette.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FilmstripPreviewTile extends StatelessWidget {
  const _FilmstripPreviewTile({
    required this.photos,
    required this.capture,
    required this.semanticLabel,
    required this.onTap,
  });

  final List<CapturedPhoto> photos;
  final ProductionCaptureController capture;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final stripPhotos = photos.take(3).toList(growable: false);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: context.palette.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: BorderSide(
            color: context.palette.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: SizedBox(
            height: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Row(
                  children: [
                    for (final item in stripPhotos)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 1,
                            vertical: 8,
                          ),
                          child: VaultPhotoThumbnail(
                            capture: item,
                            controller: capture,
                            semanticLabel: semanticLabel,
                          ),
                        ),
                      ),
                  ],
                ),
                ColoredBox(
                  color: const Color(0x66000000),
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xCC1C1C1E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0x88FFFFFF),
                        ),
                      ),
                      child: const SizedBox.square(
                        dimension: 38,
                        child: Icon(
                          Icons.play_arrow_rounded,
                          size: 22,
                          color: Color(0xFFF5F5F7),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LimeOutlinedActionButton extends StatelessWidget {
  const _LimeOutlinedActionButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.palette.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaShape.control,
        side: BorderSide(color: context.accentInk, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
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
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: context.readingText.copyWith(
                  color: onPressed == null
                      ? context.palette.onSurfaceVariant
                      : context.palette.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PrivacyAndBmiSheet extends StatefulWidget {
  const _PrivacyAndBmiSheet({
    required this.reports,
    required this.preferences,
    required this.summary,
  });

  final ReportsController reports;
  final PreferencesController preferences;
  final StudioRangeSummary summary;

  @override
  State<_PrivacyAndBmiSheet> createState() => _PrivacyAndBmiSheetState();
}

class _PrivacyAndBmiSheetState extends State<_PrivacyAndBmiSheet> {
  late final TextEditingController _heightCtrl = TextEditingController(
    text: widget.summary.profileSettings.heightMillimeters == null
        ? ''
        : UnitConverter.lengthInputInitialValue(
            widget.summary.profileSettings.heightMillimeters!,
            widget.preferences.lengthUnit == LengthUnit.ftIn
                ? LengthUnit.cm
                : widget.preferences.lengthUnit,
          ),
  );
  late final TextEditingController _feetCtrl = TextEditingController(
    text: widget.summary.profileSettings.heightMillimeters == null
        ? ''
        : UnitConverter.splitMmToFeetInches(
            widget.summary.profileSettings.heightMillimeters!,
          ).feet.toString(),
  );
  late final TextEditingController _inchesCtrl = TextEditingController(
    text: widget.summary.profileSettings.heightMillimeters == null
        ? ''
        : UnitConverter.splitMmToFeetInches(
            widget.summary.profileSettings.heightMillimeters!,
          ).inches.toStringAsFixed(1),
  );

  @override
  void dispose() {
    _heightCtrl.dispose();
    _feetCtrl.dispose();
    _inchesCtrl.dispose();
    super.dispose();
  }

  int? _resolveHeightMm() {
    final unit = widget.preferences.lengthUnit;
    if (unit == LengthUnit.ftIn) {
      final fRaw = _feetCtrl.text.trim();
      final iRaw = _inchesCtrl.text.trim().replaceAll(',', '.');
      if (fRaw.isEmpty && iRaw.isEmpty) return null;
      final feet = int.tryParse(fRaw);
      final inches = double.tryParse(iRaw.isEmpty ? '0' : iRaw);
      if (feet == null || inches == null) return null;
      return UnitConverter.parseFeetInchesToMm(
        feet,
        inches,
        heightRange: true,
      );
    }
    return UnitConverter.parseLengthInputToMm(
      _heightCtrl.text,
      unit,
      heightRange: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.reports,
      builder: (context, _) {
        final privacy = widget.reports.privacy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: SnaparaSpace.xs,
              runSpacing: SnaparaSpace.xs,
              children: [
                for (final mode in FacePrivacyMode.values)
                  SnaparaAction(
                    label: switch (mode) {
                      FacePrivacyMode.none => s.facePrivacyNone,
                      FacePrivacyMode.blur => s.facePrivacyBlur,
                      FacePrivacyMode.pixelate => s.facePrivacyPixelate,
                      FacePrivacyMode.mask => s.facePrivacyMask,
                    },
                    kind: privacy.facePrivacyMode == mode
                        ? SnaparaActionStyle.primary
                        : SnaparaActionStyle.secondary,
                    onPressed: () {
                      widget.reports.updatePrivacy(
                        privacy.copyWith(facePrivacyMode: mode),
                      );
                      unawaited(
                        widget.preferences.setExportPrivacyDefaults(
                          facePrivacyMode: mode,
                          hideIdentityOnExport: privacy.hideIdentity,
                          hideDatesOnExport: privacy.hideDates,
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaSwitchRow(
              label: s.hideIdentityExportLabel,
              value: privacy.hideIdentity,
              onChanged: (v) {
                widget.reports.updatePrivacy(privacy.copyWith(hideIdentity: v));
                unawaited(
                  widget.preferences.setExportPrivacyDefaults(
                    facePrivacyMode: privacy.facePrivacyMode,
                    hideIdentityOnExport: v,
                    hideDatesOnExport: privacy.hideDates,
                  ),
                );
              },
            ),
            SnaparaSwitchRow(
              label: s.hideDatesExportLabel,
              value: privacy.hideDates,
              onChanged: (v) {
                widget.reports.updatePrivacy(privacy.copyWith(hideDates: v));
                unawaited(
                  widget.preferences.setExportPrivacyDefaults(
                    facePrivacyMode: privacy.facePrivacyMode,
                    hideIdentityOnExport: privacy.hideIdentity,
                    hideDatesOnExport: v,
                  ),
                );
              },
            ),
            if (!widget.preferences.hideWeightTracking) ...[
              SnaparaSwitchRow(
                label: s.includeWeightOverlayLabel,
                value: !privacy.hideWeight,
                onChanged: (v) {
                  widget.reports.updatePrivacy(privacy.copyWith(hideWeight: !v));
                },
              ),
              const SizedBox(height: SnaparaSpace.sm),
            ],
            if (widget.preferences.lengthUnit == LengthUnit.ftIn)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _feetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.unitsFeetLabel),
                    ),
                  ),
                  const SizedBox(width: SnaparaSpace.md),
                  Expanded(
                    child: TextField(
                      controller: _inchesCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: s.unitsInchesLabel,
                      ),
                    ),
                  ),
                ],
              )
            else
              TextField(
                controller: _heightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: s.journeyHeightOptional(
                    DomainLabels.lengthUnitName(widget.preferences.lengthUnit),
                  ),
                ),
              ),
            const SizedBox(height: SnaparaSpace.xs),
            Text(s.weightMedicalDisclaimer, style: context.metadata),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: s.saveAction,
              onPressed: () async {
                final mm = _resolveHeightMm();
                await widget.reports.saveProfileSettings(
                  heightMillimeters: mm,
                  showBmi: false,
                  includeWeight: !widget.preferences.hideWeightTracking,
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }
}
