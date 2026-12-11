import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../presentation/production_capture_controller.dart';

class CaptureTabView extends StatelessWidget {
  const CaptureTabView({
    required this.journeys,
    required this.capture,
    super.key,
  });

  final JourneyController journeys;
  final ProductionCaptureController capture;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([journeys, capture]),
      builder: (context, _) {
        final activeJourney = journeys.activeJourney;
        if (activeJourney == null) {
          return SnaparaState(
            kind: SnaparaStateKind.empty,
            title: s.startFirstJourneyTitle,
            message: s.startFirstJourneyBody,
          );
        }

        final recent = capture.captures.take(4).toList(growable: false);
        final trashCount = capture.trashed.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SnaparaSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(activeJourney.title, style: context.sectionTitle),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(s.captureReadyBody, style: context.secondaryText),
                  const SizedBox(height: SnaparaSpace.lg),
                  Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      SnaparaAction(
                        label: s.labOpen,
                        icon: Icons.camera_alt_outlined,
                        onPressed: () => context.push('/capture/camera'),
                      ),
                      SnaparaAction(
                        label: s.labMagic,
                        icon: Icons.photo_library_outlined,
                        kind: SnaparaActionStyle.secondary,
                        onPressed: () => context.push('/capture/import'),
                      ),
                    ],
                  ),
                ],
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
                                controller: capture,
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
