import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../journeys/presentation/journey_sheet.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/capture_media.dart';
import '../presentation/production_capture_controller.dart';
import 'production_camera_page.dart';

/// Screen 14 — Smart Camera Mode Hub.
/// Provides all 5 capture modes (Full Body Capture, Mirror Selfie, Hands-Free
/// Capture, Food Scanner, Gallery Import) plus framing preview, pose/timer
/// controls, and encrypted archive access.
class CaptureTabView extends StatefulWidget {
  const CaptureTabView({
    required this.journeys,
    required this.capture,
    this.isPro = false,
    this.preferences,
    this.onSyncAll,
    super.key,
  });

  final JourneyController journeys;
  final ProductionCaptureController capture;
  final bool isPro;
  final PreferencesController? preferences;
  final VoidCallback? onSyncAll;

  @override
  State<CaptureTabView> createState() => _CaptureTabViewState();
}

class _CaptureTabViewState extends State<CaptureTabView> {
  SmartCameraMode _mode = SmartCameraMode.fullBody;
  CapturePose _pose = CapturePose.front;
  int _timerSeconds = 0;
  CameraFacing _facing = CameraFacing.rear;

  void _selectMode(SmartCameraMode mode) {
    if (mode == SmartCameraMode.foodScanner) {
      context.push('/capture/food-scanner');
      return;
    }
    if (mode == SmartCameraMode.galleryImport) {
      context.push('/capture/import');
      return;
    }
    setState(() {
      _mode = mode;
      switch (mode) {
        case SmartCameraMode.fullBody:
          _facing = CameraFacing.rear;
          _timerSeconds = 0;
        case SmartCameraMode.mirrorSelfie:
          _facing = CameraFacing.front;
          _timerSeconds = 0;
        case SmartCameraMode.handsFree:
          if (_timerSeconds == 0) _timerSeconds = 5;
        case SmartCameraMode.foodScanner:
        case SmartCameraMode.galleryImport:
          break;
      }
    });
  }

  void _openCamera() {
    context.push(
      '/capture/camera?mode=${_mode.name}&pose=${_pose.name}&timer=$_timerSeconds&facing=${_facing.name}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.journeys, widget.capture]),
      builder: (context, _) {
        final activeJourney = widget.journeys.activeJourney;
        if (activeJourney == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaHeading(s.navSmartCamera, page: true),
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

        final recent = widget.capture.captures.take(4).toList(growable: false);
        final trashCount = widget.capture.trashed.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                SnaparaHeading(s.captureSmartTitle, page: true),
                Wrap(
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const CaptureEncryptedPill(),
                    CaptureArchivePill(
                      onTap: () => context.push('/capture/archive'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            Text(
              s.cameraModeSelectHeading,
              style: context.metadata.copyWith(
                color: context.palette.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                _ModeChip(
                  icon: Icons.accessibility_new_rounded,
                  label: s.cameraModeFullBody,
                  selected: _mode == SmartCameraMode.fullBody,
                  onTap: () => _selectMode(SmartCameraMode.fullBody),
                ),
                _ModeChip(
                  icon: Icons.flip_camera_ios_outlined,
                  label: s.cameraModeMirrorSelfie,
                  selected: _mode == SmartCameraMode.mirrorSelfie,
                  onTap: () => _selectMode(SmartCameraMode.mirrorSelfie),
                ),
                _ModeChip(
                  icon: Icons.timer_outlined,
                  label: s.cameraModeHandsFree,
                  selected: _mode == SmartCameraMode.handsFree,
                  onTap: () => _selectMode(SmartCameraMode.handsFree),
                ),
                _ModeChip(
                  icon: Icons.restaurant_outlined,
                  label: s.cameraModeFoodScanner,
                  selected: false,
                  onTap: () => _selectMode(SmartCameraMode.foodScanner),
                ),
                _ModeChip(
                  icon: Icons.photo_library_outlined,
                  label: s.cameraModeGalleryImport,
                  selected: false,
                  onTap: () => _selectMode(SmartCameraMode.galleryImport),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(SnaparaSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CapturePoseSegmentedBar(
                      selected: _pose,
                      onSelected: (next) => setState(() => _pose = next),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.labOpen,
                      icon: Icons.camera_alt_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: _openCamera,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 204),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainerLowest,
                            borderRadius: SnaparaShape.surface,
                            border: Border.all(color: context.hairlineColor),
                          ),
                          child: ClipRRect(
                            borderRadius: SnaparaShape.surface,
                            child: AspectRatio(
                              aspectRatio: 3 / 4,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CustomPaint(
                                    painter: CaptureFramingGuidePainter(
                                      context.palette.onSurface,
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.topCenter,
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        top: 10,
                                        left: 8,
                                        right: 8,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: CaptureTimerSegmentedBar(
                                          seconds: _timerSeconds,
                                          onSelected: (sec) => setState(
                                            () => _timerSeconds = sec,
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                SnaparaAction(
                  label: s.labMagic,
                  icon: Icons.photo_library_outlined,
                  kind: SnaparaActionStyle.secondary,
                  outlined: true,
                  onPressed: () => context.push('/capture/import'),
                ),
                InkWell(
                  onTap: _openCamera,
                  customBorder: const CircleBorder(),
                  splashFactory: NoSplash.splashFactory,
                  child: Semantics(
                    button: true,
                    label: s.labCapture,
                    child: Container(
                      width: 68,
                      height: 68,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.palette.primary,
                          width: 2.5,
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.palette.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: ColorFiltered(
                            colorFilter: ColorFilter.mode(
                              context.palette.onPrimary,
                              BlendMode.srcIn,
                            ),
                            child: const SnaparaBrandMark(size: 28),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  selected: _facing == CameraFacing.front,
                  child: SnaparaIconButton(
                    label: s.showcaseFlip,
                    icon: Icons.cameraswitch_outlined,
                    selected: _facing == CameraFacing.front,
                    onPressed: () => setState(() {
                      _facing = _facing == CameraFacing.rear
                          ? CameraFacing.front
                          : CameraFacing.rear;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.xl),
            if (recent.isNotEmpty) ...[
              ResponsiveSectionHeader(
                title: SnaparaHeading(s.showcaseLibrary),
                action: SnaparaAction(
                  label: s.showcaseLibrary,
                  icon: Icons.grid_view_rounded,
                  kind: SnaparaActionStyle.plain,
                  onPressed: () => context.push('/capture/archive'),
                ),
              ),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaPhotoGrid(
                tiles: [
                  for (final photo in recent)
                    InkWell(
                      onTap: () => context.push('/capture/archive'),
                      borderRadius: SnaparaShape.media,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: SnaparaShape.media,
                            child: AspectRatio(
                              aspectRatio: .75,
                              child: VaultPhotoThumbnail(
                                capture: photo,
                                controller: widget.capture,
                                semanticLabel:
                                    '${DomainLabels.capturePose(s, photo.pose)}, ${DateFormat.MMMd(locale).format(photo.takenAt.toLocal())}',
                              ),
                            ),
                          ),
                          const SizedBox(height: SnaparaSpace.xs),
                          Text(
                            '${DomainLabels.capturePose(s, photo.pose)} · ${DateFormat.MMMd(locale).format(photo.takenAt.toLocal())}',
                            style: context.metadata,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.xl),
            ],
            SnaparaGroup(
              rows: [
                SnaparaRow(
                  icon: Icons.photo_library_outlined,
                  title: s.showcaseLibrary,
                  onTap: () => context.push('/capture/archive'),
                ),
                SnaparaRow(
                  icon: Icons.compare_outlined,
                  title: s.showcaseCompare,
                  onTap: () => context.push('/capture/compare'),
                ),
                SnaparaRow(
                  icon: Icons.delete_outline_rounded,
                  title: s.recentlyDeletedTitle,
                  subtitle: trashCount > 0 ? '$trashCount' : null,
                  onTap: () => context.push('/capture/archive?trash=1'),
                ),
              ],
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

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? palette.primary : palette.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: BorderSide(
            color: selected ? palette.primary : context.hairlineColor,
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
                vertical: SnaparaSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? palette.onPrimary : palette.onSurface,
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Flexible(
                    child: Text(
                      label,
                      style: context.secondaryText.copyWith(
                        color: selected ? palette.onPrimary : palette.onSurface,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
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
