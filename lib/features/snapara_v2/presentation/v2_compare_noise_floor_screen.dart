import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 19 — Snapara 2.0 Compare and Noise Floor.
///
/// Side-by-side `A` and `B` frames with source tags (`Imported photo`,
/// `Snapara capture`), `Comparison quality` card (`Conditions consistent`,
/// `Lighting`, `Framing`, `Pose`, `Distance`), explicit noise-floor caveat,
/// `Change dates` / `Create film` actions, and confirmed 5-tab bottom shell.
class V2CompareNoiseFloorScreen extends StatelessWidget {
  const V2CompareNoiseFloorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final rows = [
      (s.v2ReviewQualityLighting, s.v2ReviewQualityGood),
      (s.v2ReviewQualityFraming, s.v2ReviewQualityGood),
      (s.v2ReviewQualityPose, s.v2ReviewQualityGood),
      (s.v2ReviewQualityDistance, s.v2ReviewQualityGood),
    ];

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.v2MirrorCompareAction,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2CompareHeaderSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: _ComparePhotoFrame(
                                tag: 'A',
                                dateLabel: 'Jan 2024',
                                sourceTag: s.v2MirrorImportedPhotoTag,
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _ComparePhotoFrame(
                                tag: 'B',
                                dateLabel: 'Dec 2026',
                                sourceTag: s.v2MirrorCaptureTag,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2CompareQualityCardTitle,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: SnaparaV2Colors.lime.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: SnaparaV2Radius.pill,
                                      border: Border.all(
                                        color: SnaparaV2Colors.limeSoft
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      child: Text(
                                        s.v2CompareConditionsConsistent,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.limeSoft,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              for (var i = 0; i < rows.length; i++) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          rows[i].$1,
                                          style: const TextStyle(
                                            color:
                                                SnaparaV2Colors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        rows[i].$2,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.limeSoft,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (i < rows.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: SnaparaV2Colors.hairline,
                                  ),
                              ],
                              const SizedBox(height: SnaparaV2Space.sm),
                              Text(
                                s.v2CompareNoiseFloorCaveat,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: OutlinedButton(
                                  onPressed: () => context.go(
                                    SnaparaV2Routes.compareDatePicker,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        SnaparaV2Colors.surfaceElevated,
                                    foregroundColor:
                                        SnaparaV2Colors.textPrimary,
                                    side: const BorderSide(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                  ),
                                  child: Text(
                                    s.v2CompareChangeDates,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: SnaparaV2PrimaryButton(
                                label: s.v2MirrorCreateFilmAction,
                                icon: Icons.movie_creation_outlined,
                                onPressed: () => context.go(
                                  SnaparaV2Routes.photoDetail,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                _CompareBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComparePhotoFrame extends StatelessWidget {
  const _ComparePhotoFrame({
    required this.tag,
    required this.dateLabel,
    required this.sourceTag,
  });

  final String tag;
  final String dateLabel;
  final String sourceTag;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 204,
      decoration: BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        borderRadius: SnaparaV2Radius.card,
        border: Border.all(color: SnaparaV2Colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const SnaparaV2TimelineHero(height: 204),
          Positioned(
            left: 8,
            top: 8,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: const BoxDecoration(
                    color: SnaparaV2Colors.lime,
                    borderRadius: SnaparaV2Radius.pill,
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      color: SnaparaV2Colors.onLime,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: SnaparaV2Colors.canvas.withValues(alpha: 0.78),
                borderRadius: SnaparaV2Radius.pill,
                border: Border.all(color: SnaparaV2Colors.hairline),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  sourceTag,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareBottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        border: Border(top: BorderSide(color: SnaparaV2Colors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: SnaparaV2Space.sm,
        horizontal: SnaparaV2Space.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in SnaparaV2Tab.values)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tab.icon,
                  size: 20,
                  color: tab == SnaparaV2Tab.mirror
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.mirror
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.mirror
                        ? SnaparaV2Colors.lime
                        : SnaparaV2Colors.textMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
