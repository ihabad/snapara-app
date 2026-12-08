import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_scaffold.dart';
import 'showcase_widgets.dart';

class ReportsPreview extends StatelessWidget {
  const ReportsPreview({super.key});

  void _previewFilm(BuildContext context, {required bool auto}) {
    final strings = context.strings;
    showSnaparaSheet<void>(
      context,
      title: auto ? strings.showcaseAutoMovie : strings.showcaseLifeMovie,
      closeLabel: strings.showcaseClose,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StudioStill(auto: auto),
          const SizedBox(height: SnaparaSpace.md),
          Text(strings.showcasePreviewNotice, style: context.secondaryText),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PreviewTitle(strings.showcaseStudio),
        const SizedBox(height: SnaparaSpace.lg),
        _StudioFeature(
          title: strings.showcaseAutoMovie,
          detail: strings.showcaseAutoMovieBody,
          onPressed: () => _previewFilm(context, auto: true),
          auto: true,
        ),
        const SizedBox(height: SnaparaSpace.xl),
        _StudioFeature(
          title: strings.showcaseLifeMovie,
          detail: strings.showcaseLifeMovieBody,
          onPressed: () => _previewFilm(context, auto: false),
          auto: false,
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaGroup(
          surface: false,
          inset: 36,
          rows: [
            SnaparaRow(
              icon: Icons.description_outlined,
              title: strings.showcaseMakeReport,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.ios_share_rounded,
              title: strings.showcaseShareCard,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.chat_bubble_outline_rounded,
              title: strings.showcaseCoach,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.bookmark_border_rounded,
              title: strings.showcaseSaved,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaStatus(
          strings.showcasePrivateStudio,
          icon: Icons.lock_outline_rounded,
        ),
      ],
    );
  }
}

class _StudioFeature extends StatelessWidget {
  const _StudioFeature({
    required this.title,
    required this.detail,
    required this.onPressed,
    required this.auto,
  });
  final String title;
  final String detail;
  final VoidCallback onPressed;
  final bool auto;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: title,
        button: true,
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          borderRadius: SnaparaShape.media,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Stack(
              alignment: AlignmentDirectional.bottomEnd,
              children: [
                _StudioStill(auto: auto),
                Padding(
                  padding: const EdgeInsets.all(SnaparaSpace.md),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black87,
                    ),
                    child: SizedBox.square(
                      dimension: 42,
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: context.palette.onSurface,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: SnaparaSpace.md),
      SnaparaHeading(title),
      const SizedBox(height: 2),
      Text(detail, style: context.secondaryText),
    ],
  );
}

class _StudioStill extends StatelessWidget {
  const _StudioStill({required this.auto});
  final bool auto;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: auto ? 2.06 : 2.9,
    child: auto
        ? const Row(
            children: [
              Expanded(
                child: PreviewPhoto(
                  photo: PreviewPhotoAsset.first,
                  alignment: Alignment.topCenter,
                  decorative: true,
                ),
              ),
              SizedBox(width: 3),
              Expanded(
                child: PreviewPhoto(
                  alignment: Alignment.topCenter,
                  decorative: true,
                ),
              ),
            ],
          )
        : const PreviewPhoto(alignment: Alignment(0, -.9), decorative: true),
  );
}
