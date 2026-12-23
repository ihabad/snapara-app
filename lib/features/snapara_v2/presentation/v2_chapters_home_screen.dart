import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 25 — Snapara 2.0 Chapters Home.
///
/// Header with `SNAPARA` logo/wordmark, `Chapters` title, `Start with a
/// question.`, lime `+` button, active `Consistency Chapter` card, `Completed`
/// (`Sleep Routine`), `Paused` (`Morning Walks` + `Resume`), `Create chapter`
/// button, and confirmed 5-tab bottom shell with `Chapters` active.
class V2ChaptersHomeScreen extends StatefulWidget {
  const V2ChaptersHomeScreen({super.key});

  @override
  State<V2ChaptersHomeScreen> createState() => _V2ChaptersHomeScreenState();
}

class _V2ChaptersHomeScreenState extends State<V2ChaptersHomeScreen> {
  bool _morningWalksResumed = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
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
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.v2TabChapters,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                  Text(
                                    s.v2ChaptersSubtitle,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: s.v2ChaptersCreateAction,
                              onPressed: () => context.go(
                                SnaparaV2Routes.chapterTemplates,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: SnaparaV2Colors.lime,
                                foregroundColor: SnaparaV2Colors.onLime,
                                minimumSize: const Size(38, 38),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 22),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
                          child: InkWell(
                            onTap: () => context.go(
                              SnaparaV2Routes.activeChapterDetail,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: SnaparaV2Colors.lime,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      s.v2ChaptersActiveBadge,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.limeSoft,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.v2ArchiveSearchConsistencyChapter,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.v2ChaptersConsistencyQuestion,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: SnaparaV2Space.sm + 2),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: SnaparaV2Radius.pill,
                                        child: const LinearProgressIndicator(
                                          value: 5 / 8,
                                          minHeight: 4,
                                          backgroundColor:
                                              SnaparaV2Colors.surfaceElevated,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                SnaparaV2Colors.lime,
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: SnaparaV2Space.sm),
                                    Text(
                                      s.v2ChaptersProgressWeeks,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: SnaparaV2Space.md),
                                _ChapterMetricRow(
                                  icon: Icons.photo_library_outlined,
                                  label: s.v2ChaptersPlannedPhotos,
                                ),
                                const Divider(
                                  height: 14,
                                  color: SnaparaV2Colors.hairline,
                                ),
                                _ChapterMetricRow(
                                  icon: Icons.camera_alt_outlined,
                                  label: s.v2ChaptersCapturedCount,
                                ),
                                const Divider(
                                  height: 14,
                                  color: SnaparaV2Colors.hairline,
                                ),
                                _ChapterMetricRow(
                                  icon: Icons.calendar_today_outlined,
                                  label: s.v2ChaptersNextCaptureFri,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2ChaptersCompletedLabel,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.v2TimelineChapterSleepRoutine,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 14,
                                    color: SnaparaV2Colors.limeSoft,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.v2ChaptersSupportedByEvidence,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _morningWalksResumed
                                          ? s.v2ChaptersActiveBadge
                                          : s.v2ChaptersPausedLabel,
                                      style: TextStyle(
                                        color: _morningWalksResumed
                                            ? SnaparaV2Colors.limeSoft
                                            : SnaparaV2Colors.textMuted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.v2ChaptersMorningWalks,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => setState(
                                  () => _morningWalksResumed =
                                      !_morningWalksResumed,
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor:
                                      SnaparaV2Colors.surfaceElevated,
                                  foregroundColor: SnaparaV2Colors.textPrimary,
                                  side: const BorderSide(
                                    color: SnaparaV2Colors.hairline,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: SnaparaV2Radius.control,
                                  ),
                                  minimumSize: const Size(0, 34),
                                ),
                                child: Text(
                                  _morningWalksResumed
                                      ? s.v2ChaptersPausedLabel
                                      : s.v2ChaptersResumeAction,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              SnaparaV2Routes.chapterTemplates,
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: SnaparaV2Colors.surfaceElevated,
                              foregroundColor: SnaparaV2Colors.textPrimary,
                              side: const BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: SnaparaV2Radius.control,
                              ),
                            ),
                            icon: const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 16,
                            ),
                            label: Text(
                              s.v2ChaptersCreateAction,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const _ChaptersBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterMetricRow extends StatelessWidget {
  const _ChapterMetricRow({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: SnaparaV2Colors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          size: 15,
          color: SnaparaV2Colors.textMuted,
        ),
      ],
    );
  }
}

class _ChaptersBottomNav extends StatelessWidget {
  const _ChaptersBottomNav();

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
