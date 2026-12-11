import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/capture_media.dart';
import '../presentation/production_capture_controller.dart';
import 'production_camera_page.dart';

class CaptureTabView extends StatefulWidget {
  const CaptureTabView({
    required this.journeys,
    required this.capture,
    super.key,
  });

  final JourneyController journeys;
  final ProductionCaptureController capture;

  @override
  State<CaptureTabView> createState() => _CaptureTabViewState();
}

class _CaptureTabViewState extends State<CaptureTabView> {
  CapturePose _pose = CapturePose.front;
  int _timerSeconds = 0;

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
              SnaparaHeading(s.showcaseCamera, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaState(
                kind: SnaparaStateKind.empty,
                title: s.startFirstJourneyTitle,
                message: s.startFirstJourneyBody,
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
                SnaparaHeading(s.showcaseCapture, page: true),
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
            CapturePoseSegmentedBar(
              selected: _pose,
              onSelected: (next) => setState(() => _pose = next),
            ),
            const SizedBox(height: SnaparaSpace.md),
            CaptureTimerSegmentedBar(
              seconds: _timerSeconds,
              onSelected: (sec) => setState(() => _timerSeconds = sec),
            ),
            const SizedBox(height: SnaparaSpace.md),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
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
                SnaparaAction(
                  label: s.labOpen,
                  icon: Icons.camera_alt_outlined,
                  onPressed: () => context.push(
                    '/capture/camera?pose=${_pose.name}&timer=$_timerSeconds',
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.palette.surfaceContainerLowest,
                    borderRadius: SnaparaShape.surface,
                    border: Border.all(
                      color: context.palette.outlineVariant.withValues(
                        alpha: 0.65,
                      ),
                    ),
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
                          const PositionedDirectional(
                            top: 10,
                            end: 10,
                            child: CaptureEncryptedPill(onDarkFrame: true),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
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
