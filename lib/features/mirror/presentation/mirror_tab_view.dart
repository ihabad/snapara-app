import 'dart:async';
import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_tab_view.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../timeline/presentation/today_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../domain/mirror_models.dart';
import 'habit_review_sheet.dart';
import 'habit_voice_sheet.dart';
import 'mirror_controller.dart';
import 'mirror_duration_sheet.dart';

enum _MirrorTabSection { mirror, progress }

/// Unified Mirror tab hosting Screens 21–23 (Main Mirror, Avatar Experience,
/// Live Preview), Screen 24 (Custom Transformation Duration), and Screens
/// 25–27 (Expandable Edit Habits, Voice Input & Review AI-Organized Habits),
/// with a top `Mirror | Progress` switcher preserving full access to
/// `ProgressTabView`.
class MirrorTabView extends StatefulWidget {
  const MirrorTabView({
    required this.mirror,
    required this.journeys,
    required this.today,
    required this.lifestyle,
    required this.progress,
    required this.preferences,
    required this.onSyncAll,
    this.isPro = false,
    this.capture,
    super.key,
  });

  final MirrorController mirror;
  final JourneyController journeys;
  final TodayController today;
  final LifestyleController lifestyle;
  final ProgressController progress;
  final PreferencesController preferences;
  final VoidCallback onSyncAll;
  final bool isPro;
  final ProductionCaptureController? capture;

  @override
  State<MirrorTabView> createState() => _MirrorTabViewState();
}

class _MirrorTabViewState extends State<MirrorTabView> {
  _MirrorTabSection _section = _MirrorTabSection.mirror;
  MirrorHabitCategory _selectedCategory = MirrorHabitCategory.nutrition;
  final TextEditingController _habitInputController = TextEditingController();
  String? _requestedPhotoId;
  bool _savingHabits = false;

  @override
  void dispose() {
    _habitInputController.dispose();
    super.dispose();
  }

  void _ensureLatestPhotoLoaded() {
    final capture = widget.capture;
    if (capture == null || capture.captures.isEmpty) return;
    final latest = capture.captures.first;
    if (_requestedPhotoId == latest.id &&
        capture.cachedThumbnail(latest.id) != null) {
      return;
    }
    _requestedPhotoId = latest.id;
    unawaited(capture.ensureThumbnail(latest.id));
  }

  Future<void> _openDurationSheet() async {
    final chosen = await showMirrorDurationSheet(
      context,
      initialDays: widget.mirror.horizonDays,
    );
    if (chosen != null && mounted) {
      widget.mirror.setHorizonDays(chosen);
    }
  }

  Future<void> _runSimulation(Uint8List? currentPhotoBytes) async {
    final habits = [
      for (final h in widget.lifestyle.dayData.habits) h.title,
    ];
    await widget.mirror.requestSimulation(
      hasExternalAiConsent: widget.preferences.externalAiConsentGranted,
      experienceMode: widget.preferences.mirrorExperienceMode,
      habitSummaries: habits,
      currentPhotoBytes: currentPhotoBytes,
    );
  }

  Future<void> _openVoiceInput({required bool startImmediately}) async {
    final transcript = await showHabitVoiceSheet(
      context,
      transcriber: widget.mirror.voiceTranscriber,
      initialText: _habitInputController.text.trim(),
      startImmediately: startImmediately,
    );
    if (!mounted || transcript == null || transcript.trim().isEmpty) return;
    _habitInputController.text = transcript;
    await _organizeAndReview(transcript);
  }

  Future<void> _organizeAndReview(String rawText) async {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty || !mounted) return;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final drafts = await widget.mirror.organizeHabits(
      rawInput: trimmed,
      localeTag: localeTag,
      fallbackCategory: _selectedCategory,
    );
    if (!mounted || drafts.isEmpty) return;
    final confirmed = await showHabitReviewSheet(
      context,
      initialDrafts: drafts,
    );
    if (!mounted || confirmed == null || confirmed.isEmpty) return;
    await _saveConfirmedHabits(confirmed);
  }

  Future<void> _saveConfirmedHabits(List<MirrorHabitDraft> confirmed) async {
    if (_savingHabits) return;
    var activeJourney = widget.journeys.activeJourney;
    if (activeJourney == null) {
      await showJourneyEditorSheet(
        context,
        controller: widget.journeys,
        isPro: widget.isPro,
        preferences: widget.preferences,
      );
      if (!mounted) return;
      activeJourney = widget.journeys.activeJourney;
      if (activeJourney == null) return;
    }

    setState(() => _savingHabits = true);
    final s = AppLocalizations.of(context);
    var savedCount = 0;
    for (final draft in confirmed) {
      final categoryLabel = localizedMirrorCategoryLabel(s, draft.category);
      final title = draft.toVaultHabitTitle(categoryLabel);
      final ok = await widget.lifestyle.createHabit(
        journeyId: activeJourney.id,
        title: title,
      );
      if (ok) savedCount++;
    }
    if (!mounted) return;
    setState(() => _savingHabits = false);
    if (savedCount > 0) {
      _habitInputController.clear();
      widget.onSyncAll();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).mirrorReviewSavedNotice(savedCount),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaSegments<_MirrorTabSection>(
          choices: {
            _MirrorTabSection.mirror: s.mirrorSegmentMirror,
            _MirrorTabSection.progress: s.mirrorSegmentProgress,
          },
          value: _section,
          onChanged: (next) => setState(() => _section = next),
        ),
        const SizedBox(height: SnaparaSpace.md),
        if (_section == _MirrorTabSection.progress)
          ProgressTabView(
            journeys: widget.journeys,
            today: widget.today,
            progress: widget.progress,
            preferences: widget.preferences,
            onSyncAll: widget.onSyncAll,
            isPro: widget.isPro,
            capture: widget.capture,
          )
        else
          _buildMirrorExperience(context),
      ],
    );
  }

  Widget _buildMirrorExperience(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.mirror,
        widget.preferences,
        widget.lifestyle,
        widget.journeys,
        ?widget.capture,
      ]),
      builder: (context, _) {
        final mode = widget.preferences.mirrorExperienceMode;
        final isAvatar = mode == MirrorExperienceMode.avatar;
        final hasConsent = widget.preferences.externalAiConsentGranted;
        final horizonDays = widget.mirror.horizonDays;
        final horizonLabel = formatMirrorHorizonLabel(s, horizonDays);

        if (!isAvatar) {
          _ensureLatestPhotoLoaded();
        }
        final latestPhoto =
            (widget.capture != null && widget.capture!.captures.isNotEmpty)
            ? widget.capture!.captures.first
            : null;
        final currentPhotoBytes = latestPhoto == null
            ? null
            : widget.capture!.cachedThumbnail(latestPhoto.id);
        final simResult = widget.mirror.lastSimulation;
        final simBytes =
            widget.mirror.simulationStatus == MirrorSimulationStatus.ready
            ? simResult?.imageBytes
            : null;
        final activeHabits = widget.lifestyle.dayData.habits;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Screen 22 (Avatar) vs Screen 23 (Live Preview) mode switch.
            SnaparaSegments<MirrorExperienceMode>(
              choices: {
                MirrorExperienceMode.avatar: s.onboardingExperienceAvatarTitle,
                MirrorExperienceMode.livePreview:
                    s.onboardingExperienceLiveTitle,
              },
              value: mode,
              onChanged: (next) =>
                  unawaited(widget.preferences.setMirrorExperienceMode(next)),
            ),
            const SizedBox(height: SnaparaSpace.md),

            // Main Full-Body Transformation Visualization Card (Screens 21–23).
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
                boxShadow: context.subtleCardShadow,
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
                              s.mirrorAiSimulationBadge,
                              style: context.metadata.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.pureBlack,
                              ),
                            ),
                          ),
                        ),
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
                              horizonLabel,
                              style: context.metadata.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    // Before / Split / After comparison controls in a compact container.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.surfaceContainer,
                        borderRadius: SnaparaShape.control,
                        border: Border.all(color: context.hairlineColor),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Wrap(
                          spacing: SnaparaSpace.xs,
                          runSpacing: SnaparaSpace.xs,
                          children: [
                            _SmallModePill(
                              label: s.mirrorCompareSplit,
                              selected:
                                  widget.mirror.compareMode ==
                                  MirrorCompareMode.split,
                              onTap: () => widget.mirror.setCompareMode(
                                MirrorCompareMode.split,
                              ),
                            ),
                            _SmallModePill(
                              label: s.mirrorCompareBefore,
                              selected:
                                  widget.mirror.compareMode ==
                                  MirrorCompareMode.before,
                              onTap: () => widget.mirror.setCompareMode(
                                MirrorCompareMode.before,
                              ),
                            ),
                            _SmallModePill(
                              label: s.mirrorCompareAfter,
                              selected:
                                  widget.mirror.compareMode ==
                                  MirrorCompareMode.after,
                              onTap: () => widget.mirror.setCompareMode(
                                MirrorCompareMode.after,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    _MirrorComparisonStage(
                      isAvatar: isAvatar,
                      avatarStyle: widget.mirror.avatarStyle,
                      currentPhotoBytes: currentPhotoBytes,
                      simulationBytes: simBytes,
                      simulationStatus: widget.mirror.simulationStatus,
                      hasConsent: hasConsent,
                      horizonLabel: horizonLabel,
                      compareMode: widget.mirror.compareMode,
                      splitFraction: widget.mirror.splitFraction,
                      onSplitChanged: widget.mirror.setSplitFraction,
                      onOpenCamera: () =>
                          context.go(SnaparaTab.smartCamera.path),
                    ),
                    if (widget.mirror.compareMode ==
                        MirrorCompareMode.split) ...[
                      const SizedBox(height: SnaparaSpace.xs),
                      Slider.adaptive(
                        value: widget.mirror.splitFraction,
                        min: 0.1,
                        max: 0.9,
                        activeColor: context.accentInk,
                        onChanged: widget.mirror.setSplitFraction,
                      ),
                    ],
                    if (isAvatar) ...[
                      const SizedBox(height: SnaparaSpace.sm),
                      Text(
                        s.mirrorAvatarStyleLabel,
                        style: context.metadata.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: SnaparaSpace.xs),
                      Wrap(
                        spacing: SnaparaSpace.xs,
                        runSpacing: SnaparaSpace.xs,
                        children: [
                          _SmallModePill(
                            label: s.mirrorAvatarBalanced,
                            selected:
                                widget.mirror.avatarStyle ==
                                MirrorAvatarStyle.balanced,
                            onTap: () => widget.mirror.setAvatarStyle(
                              MirrorAvatarStyle.balanced,
                            ),
                          ),
                          _SmallModePill(
                            label: s.mirrorAvatarAthletic,
                            selected:
                                widget.mirror.avatarStyle ==
                                MirrorAvatarStyle.athletic,
                            onTap: () => widget.mirror.setAvatarStyle(
                              MirrorAvatarStyle.athletic,
                            ),
                          ),
                          _SmallModePill(
                            label: s.mirrorAvatarLean,
                            selected:
                                widget.mirror.avatarStyle ==
                                MirrorAvatarStyle.lean,
                            onTap: () => widget.mirror.setAvatarStyle(
                              MirrorAvatarStyle.lean,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: SnaparaSpace.md),
                    Text(
                      s.mirrorSimulationDisclaimer,
                      style: context.metadata.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    if (!hasConsent)
                      _MirrorNoticeBanner(
                        icon: Icons.shield_outlined,
                        title: s.mirrorConsentRequiredTitle,
                        body: s.mirrorConsentRequiredBody,
                        action: SnaparaAction(
                          label: s.mirrorReviewConsentAction,
                          kind: SnaparaActionStyle.secondary,
                          outlined: true,
                          onPressed: () => context.push(
                            '/onboarding/camera-consent?return=1',
                          ),
                        ),
                      )
                    else ...[
                      SnaparaAction(
                        label:
                            widget.mirror.simulationStatus ==
                                MirrorSimulationStatus.loading
                            ? s.mirrorGeneratingPreview
                            : s.mirrorGeneratePreviewAction,
                        icon: Icons.auto_awesome_outlined,
                        onPressed:
                            widget.mirror.simulationStatus ==
                                MirrorSimulationStatus.loading
                            ? null
                            : () => _runSimulation(currentPhotoBytes),
                      ),
                      if (widget.mirror.simulationStatus ==
                          MirrorSimulationStatus.unavailable) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        _MirrorNoticeBanner(
                          icon: Icons.info_outline_rounded,
                          title: s.mirrorSimulationUnavailableTitle,
                          body: s.mirrorSimulationUnavailableBody,
                        ),
                      ] else if (widget.mirror.simulationStatus ==
                          MirrorSimulationStatus.failed) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        _MirrorNoticeBanner(
                          icon: Icons.error_outline_rounded,
                          title: s.mirrorSimulationUnavailableTitle,
                          body: s.mirrorSimulationFailedBody,
                        ),
                      ],
                    ],
                    const SizedBox(height: SnaparaSpace.lg),
                    const SnaparaDivider(),
                    const SizedBox(height: SnaparaSpace.sm),
                    // Transformation Horizon Selector (opens Screen 24 for Custom > 1y).
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: SnaparaSpace.xs,
                      runSpacing: SnaparaSpace.xs,
                      children: [
                        Text(s.mirrorHorizonHeading, style: context.cardTitle),
                        TextButton(
                          onPressed: _openDurationSheet,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(
                              SnaparaSpace.minTarget,
                              SnaparaSpace.minTarget,
                            ),
                          ),
                          child: Text(horizonLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Wrap(
                      spacing: SnaparaSpace.xs,
                      runSpacing: SnaparaSpace.xs,
                      children: [
                        for (final days in MirrorHorizon.presetDays)
                          _SmallModePill(
                            label: s.mirrorHorizonShortDays(days),
                            selected: horizonDays == days,
                            onTap: () => widget.mirror.setHorizonDays(days),
                          ),
                        _SmallModePill(
                          label: s.mirrorHorizonCustom,
                          selected: !MirrorHorizon.isPreset(horizonDays),
                          onTap: _openDurationSheet,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: SnaparaSpace.md),

            // Screen 25 — Expandable Edit Habits Panel (5 categories + typing + Press & Hold voice).
            Material(
              color: palette.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: SnaparaShape.card,
                side: BorderSide(color: context.hairlineColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: () => widget.mirror.toggleHabitsExpanded(),
                    splashFactory: NoSplash.splashFactory,
                    child: Padding(
                      padding: const EdgeInsets.all(SnaparaSpace.lg),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.mirrorEditHabitsTitle,
                                  style: context.cardTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.mirrorEditHabitsSubtitle,
                                  style: context.secondaryText,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SnaparaSpace.sm),
                          if (activeHabits.isNotEmpty) ...[
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: palette.surfaceContainerHigh,
                                borderRadius: SnaparaShape.pill,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  '${activeHabits.length}',
                                  style: context.metadata.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: palette.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: SnaparaSpace.xs),
                          ],
                          Icon(
                            widget.mirror.habitsExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: palette.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.mirror.habitsExpanded) ...[
                    const SnaparaDivider(),
                    Padding(
                      padding: const EdgeInsets.all(SnaparaSpace.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: SnaparaSpace.xs,
                            runSpacing: SnaparaSpace.xs,
                            children: [
                              for (final cat in MirrorHabitCategory.values)
                                _SmallModePill(
                                  icon: mirrorCategoryIcon(cat),
                                  label: localizedMirrorCategoryLabel(s, cat),
                                  selected: _selectedCategory == cat,
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                ),
                            ],
                          ),
                          const SizedBox(height: SnaparaSpace.md),
                          SnaparaField(
                            label: s.mirrorHabitInputLabel,
                            hintText: s.mirrorHabitInputHint,
                            controller: _habitInputController,
                            externalLabel: true,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: _organizeAndReview,
                          ),
                          const SizedBox(height: SnaparaSpace.md),
                          SnaparaAction(
                            label: s.mirrorHabitOrganizeAction,
                            icon: Icons.checklist_rounded,
                            onPressed:
                                _habitInputController.text.trim().isEmpty ||
                                    _savingHabits
                                ? null
                                : () => _organizeAndReview(
                                    _habitInputController.text,
                                  ),
                          ),
                          const SizedBox(height: SnaparaSpace.sm),
                          Semantics(
                            button: true,
                            label: s.mirrorHabitVoiceHoldAction,
                            hint: s.mirrorHabitVoiceTapHint,
                            child: GestureDetector(
                              onLongPressStart: (_) => unawaited(
                                _openVoiceInput(startImmediately: true),
                              ),
                              child: SnaparaAction(
                                label: s.mirrorHabitVoiceHoldAction,
                                icon: Icons.mic_none_rounded,
                                kind: SnaparaActionStyle.secondary,
                                outlined: true,
                                onPressed: () =>
                                    _openVoiceInput(startImmediately: false),
                              ),
                            ),
                          ),
                          const SizedBox(height: SnaparaSpace.md),
                          if (activeHabits.isEmpty)
                            Text(
                              s.mirrorHabitEmptyNotice,
                              style: context.secondaryText,
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final habit in activeHabits) ...[
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: palette.surfaceContainer,
                                      borderRadius: SnaparaShape.control,
                                      border: Border.all(
                                        color: context.hairlineColor,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: SnaparaSpace.md,
                                        vertical: SnaparaSpace.sm,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 18,
                                            color: context.accentInk,
                                          ),
                                          const SizedBox(
                                            width: SnaparaSpace.sm,
                                          ),
                                          Expanded(
                                            child: Text(
                                              habit.title,
                                              style: context.readingText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: SnaparaSpace.xs + 2),
                                ],
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MirrorComparisonStage extends StatelessWidget {
  const _MirrorComparisonStage({
    required this.isAvatar,
    required this.avatarStyle,
    required this.currentPhotoBytes,
    required this.simulationBytes,
    required this.simulationStatus,
    required this.hasConsent,
    required this.horizonLabel,
    required this.compareMode,
    required this.splitFraction,
    required this.onSplitChanged,
    required this.onOpenCamera,
  });

  final bool isAvatar;
  final MirrorAvatarStyle avatarStyle;
  final Uint8List? currentPhotoBytes;
  final Uint8List? simulationBytes;
  final MirrorSimulationStatus simulationStatus;
  final bool hasConsent;
  final String horizonLabel;
  final MirrorCompareMode compareMode;
  final double splitFraction;
  final ValueChanged<double> onSplitChanged;
  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    final beforePane = _BeforePane(
      isAvatar: isAvatar,
      avatarStyle: avatarStyle,
      currentPhotoBytes: currentPhotoBytes,
      onOpenCamera: onOpenCamera,
    );
    final afterPane = _AfterSimulationPane(
      simulationBytes: simulationBytes,
      simulationStatus: simulationStatus,
      hasConsent: hasConsent,
      horizonLabel: horizonLabel,
      isAvatar: isAvatar,
      avatarStyle: avatarStyle,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 300),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLowest,
            borderRadius: SnaparaShape.surface,
            border: Border.all(color: context.hairlineColor),
          ),
          child: ClipRRect(
            borderRadius: SnaparaShape.surface,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                if (compareMode == MirrorCompareMode.before) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      beforePane,
                      _StageCornerBadge(
                        alignment: AlignmentDirectional.topStart,
                        label: isAvatar
                            ? s.mirrorCurrentAvatarLabel
                            : s.mirrorCurrentPhotoLabel,
                      ),
                    ],
                  );
                }
                if (compareMode == MirrorCompareMode.after) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      afterPane,
                      _StageCornerBadge(
                        alignment: AlignmentDirectional.topEnd,
                        label: s.mirrorAfterLabel,
                        accent: true,
                      ),
                    ],
                  );
                }

                final dividerX = width * splitFraction;
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (details) {
                    if (width <= 0) return;
                    onSplitChanged(
                      (details.localPosition.dx / width).clamp(0.1, 0.9),
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      afterPane,
                      ClipRect(
                        clipper: _LeftClipper(splitFraction),
                        child: beforePane,
                      ),
                      Positioned(
                        left: dividerX - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: AppTheme.brandAccent,
                        ),
                      ),
                      _StageCornerBadge(
                        alignment: AlignmentDirectional.topStart,
                        label: s.mirrorBeforeLabel,
                      ),
                      _StageCornerBadge(
                        alignment: AlignmentDirectional.topEnd,
                        label: s.mirrorAfterLabel,
                        accent: true,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BeforePane extends StatelessWidget {
  const _BeforePane({
    required this.isAvatar,
    required this.avatarStyle,
    required this.currentPhotoBytes,
    required this.onOpenCamera,
  });

  final bool isAvatar;
  final MirrorAvatarStyle avatarStyle;
  final Uint8List? currentPhotoBytes;
  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    if (isAvatar) {
      return CustomPaint(
        painter: _MirrorAvatarPainter(
          bodyColor: palette.onSurface.withValues(alpha: 0.78),
          guideColor: context.hairlineColor,
          style: avatarStyle,
          illustrativeAfter: false,
        ),
      );
    }

    if (currentPhotoBytes != null && currentPhotoBytes!.isNotEmpty) {
      return Image.memory(
        currentPhotoBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_outline_rounded,
              size: 36,
              color: palette.onSurfaceVariant,
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Text(
              s.mirrorNoPhotoTitle,
              textAlign: TextAlign.center,
              style: context.cardTitle,
            ),
            const SizedBox(height: SnaparaSpace.xs),
            Text(
              s.mirrorNoPhotoBody,
              textAlign: TextAlign.center,
              style: context.metadata.copyWith(color: palette.onSurfaceVariant),
            ),
            const SizedBox(height: SnaparaSpace.md),
            TextButton.icon(
              onPressed: onOpenCamera,
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  SnaparaSpace.minTarget,
                  SnaparaSpace.minTarget,
                ),
              ),
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: Text(s.mirrorOpenCameraAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _AfterSimulationPane extends StatelessWidget {
  const _AfterSimulationPane({
    required this.simulationBytes,
    required this.simulationStatus,
    required this.hasConsent,
    required this.horizonLabel,
    required this.isAvatar,
    required this.avatarStyle,
  });

  final Uint8List? simulationBytes;
  final MirrorSimulationStatus simulationStatus;
  final bool hasConsent;
  final String horizonLabel;
  final bool isAvatar;
  final MirrorAvatarStyle avatarStyle;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    if (simulationBytes != null && simulationBytes!.isNotEmpty) {
      return Image.memory(
        simulationBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(color: palette.surfaceContainer),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isAvatar)
            Opacity(
              opacity: 0.45,
              child: CustomPaint(
                painter: _MirrorAvatarPainter(
                  bodyColor: context.accentInk,
                  guideColor: context.hairlineColor,
                  style: avatarStyle,
                  illustrativeAfter: true,
                ),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SnaparaSpace.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    simulationStatus == MirrorSimulationStatus.loading
                        ? Icons.hourglass_top_rounded
                        : Icons.auto_awesome_outlined,
                    size: 28,
                    color: palette.onSurfaceVariant,
                  ),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(
                    horizonLabel,
                    textAlign: TextAlign.center,
                    style: context.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    !hasConsent
                        ? s.mirrorConsentRequiredTitle
                        : (simulationStatus ==
                                  MirrorSimulationStatus.unavailable
                              ? s.mirrorSimulationUnavailableTitle
                              : s.mirrorAiSimulationBadge),
                    textAlign: TextAlign.center,
                    style: context.metadata.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageCornerBadge extends StatelessWidget {
  const _StageCornerBadge({
    required this.alignment,
    required this.label,
    this.accent = false,
  });

  final AlignmentDirectional alignment;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent
              ? AppTheme.brandAccent
              : AppTheme.pureBlack.withValues(alpha: 0.72),
          borderRadius: SnaparaShape.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: context.metadata.copyWith(
              fontWeight: FontWeight.w700,
              color: accent ? AppTheme.pureBlack : AppTheme.pureWhite,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SmallModePill extends StatelessWidget {
  const _SmallModePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppTheme.brandAccent : palette.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.pill,
          side: BorderSide(
            color: selected ? AppTheme.brandAccent : context.hairlineColor,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: SnaparaSpace.xs + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 16,
                      color: selected ? AppTheme.pureBlack : palette.onSurface,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: context.secondaryText.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selected ? AppTheme.pureBlack : palette.onSurface,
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
  }
}

class _MirrorNoticeBanner extends StatelessWidget {
  const _MirrorNoticeBanner({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: SnaparaShape.control,
        border: Border.all(color: context.hairlineColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: palette.onSurface),
                const SizedBox(width: SnaparaSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.secondaryText.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(body, style: context.secondaryText),
                    ],
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: SnaparaSpace.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  const _LeftClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(covariant _LeftClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

class _MirrorAvatarPainter extends CustomPainter {
  const _MirrorAvatarPainter({
    required this.bodyColor,
    required this.guideColor,
    required this.style,
    required this.illustrativeAfter,
  });

  final Color bodyColor;
  final Color guideColor;
  final MirrorAvatarStyle style;
  final bool illustrativeAfter;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final guidePaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1;
    // Subtle neutral alignment guidelines (no glow or waves).
    canvas.drawLine(
      Offset(cx, size.height * 0.1),
      Offset(cx, size.height * 0.92),
      guidePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.30),
      Offset(size.width * 0.8, size.height * 0.30),
      guidePaint,
    );

    final shoulderScale = switch (style) {
      MirrorAvatarStyle.balanced => 0.17,
      MirrorAvatarStyle.athletic => 0.20,
      MirrorAvatarStyle.lean => 0.15,
    };
    final waistScale = switch (style) {
      MirrorAvatarStyle.balanced => 0.125,
      MirrorAvatarStyle.athletic => 0.12,
      MirrorAvatarStyle.lean => 0.105,
    };
    final adj = illustrativeAfter ? 0.96 : 1.0;

    final bodyPaint = Paint()
      ..color = bodyColor
      ..style = PaintingStyle.fill;

    // Head
    canvas.drawCircle(
      Offset(cx, size.height * 0.20),
      size.width * 0.082,
      bodyPaint,
    );

    // Stylized clean full-body silhouette
    final torso = Path()
      ..moveTo(cx - size.width * shoulderScale, size.height * 0.31)
      ..quadraticBezierTo(
        cx,
        size.height * 0.27,
        cx + size.width * shoulderScale,
        size.height * 0.31,
      )
      ..lineTo(cx + size.width * waistScale * adj, size.height * 0.56)
      ..lineTo(cx + size.width * (waistScale + 0.02), size.height * 0.88)
      ..lineTo(cx + size.width * 0.03, size.height * 0.88)
      ..lineTo(cx, size.height * 0.62)
      ..lineTo(cx - size.width * 0.03, size.height * 0.88)
      ..lineTo(cx - size.width * (waistScale + 0.02), size.height * 0.88)
      ..lineTo(cx - size.width * waistScale * adj, size.height * 0.56)
      ..close();
    canvas.drawPath(torso, bodyPaint);
  }

  @override
  bool shouldRepaint(covariant _MirrorAvatarPainter oldDelegate) =>
      oldDelegate.bodyColor != bodyColor ||
      oldDelegate.guideColor != guideColor ||
      oldDelegate.style != style ||
      oldDelegate.illustrativeAfter != illustrativeAfter;
}
