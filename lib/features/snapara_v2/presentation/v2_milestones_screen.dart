import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 31 — Snapara 2.0 Milestones.
///
/// Header with `SNAPARA` mark, `Milestones`, `Moments worth remembering.`,
/// featured `One year archive` card with `Create film ->`, earned rows,
/// `UPCOMING` rows, evidence-not-pressure footer, and confirmed 5-tab shell.
class V2MilestonesScreen extends StatelessWidget {
  const V2MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final earned = [
      (Icons.camera_alt_outlined, s.v2MilestonesFirstCapture, 'Jan 2026'),
      (
        Icons.collections_bookmark_outlined,
        s.v2MilestonesFirstChapter,
        'Mar 2026',
      ),
      (Icons.photo_library_outlined, s.v2MilestonesHundredPhotos, 'Oct 2026'),
    ];
    final upcoming = [
      (Icons.timeline_rounded, s.v2MilestonesFortyEightWeeks),
      (Icons.calendar_today_outlined, s.v2MilestonesTwoYear),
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
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const SnaparaBrandMark(size: 16),
                            const SizedBox(width: 6),
                            Text(
                              s.appTitle.toUpperCase(),
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2MilestonesTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2MilestonesSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderColor: SnaparaV2Colors.lime.withValues(
                            alpha: 0.4,
                          ),
                          padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                s.v2MilestonesOneYear,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Jan 2026 to Dec 2026',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.md),
                              SnaparaV2PrimaryButton(
                                label: s.v2MirrorCreateFilmAction,
                                icon: Icons.arrow_forward_rounded,
                                onPressed: () => context.go(
                                  SnaparaV2Routes.chapterPauseExtend,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        for (final item in earned) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SnaparaV2Space.md,
                              vertical: SnaparaV2Space.sm + 3,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.$1,
                                  size: 18,
                                  color: SnaparaV2Colors.textSecondary,
                                ),
                                const SizedBox(width: SnaparaV2Space.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.$2,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        item.$3,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textMuted,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: SnaparaV2Colors.lime,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.xs + 2),
                        ],
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2MilestonesUpcoming,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs + 2),
                        for (final item in upcoming) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SnaparaV2Space.md,
                              vertical: SnaparaV2Space.sm + 3,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.$1,
                                  size: 18,
                                  color: SnaparaV2Colors.textMuted,
                                ),
                                const SizedBox(width: SnaparaV2Space.md),
                                Expanded(
                                  child: Text(
                                    item.$2,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.radio_button_unchecked_rounded,
                                  size: 17,
                                  color: SnaparaV2Colors.textMuted,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.xs + 2),
                        ],
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2MilestonesEvidenceFooter,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _MilestonesBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MilestonesBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.chapters
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.chapters
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.chapters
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
