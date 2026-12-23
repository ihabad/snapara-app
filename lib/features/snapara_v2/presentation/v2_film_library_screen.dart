import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 44 — Snapara 2.0 Film Library.
///
/// Header with `SNAPARA` logo/wordmark, `Films` + `Your journey in motion`,
/// lime `+` button, featured `48 Week Journey` (`Ready`), `Consistency Chapter`
/// (`Draft`, `68%`), `Sleep Routine` (`Completed Nov 2026`, `15 seconds`),
/// `+ Create film` action, and confirmed 5-tab bottom shell.
class V2FilmLibraryScreen extends StatelessWidget {
  const V2FilmLibraryScreen({super.key});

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
                            const Spacer(),
                            IconButton(
                              tooltip: s.v2MirrorCreateFilmAction,
                              onPressed: () => context.go(
                                SnaparaV2Routes.createTransformationFilm,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: SnaparaV2Colors.lime,
                                foregroundColor: SnaparaV2Colors.onLime,
                                minimumSize: const Size(36, 36),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        Text(
                          s.v2FilterFilms,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                        Text(
                          s.v2FilmLibrarySubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: InkWell(
                            onTap: () => context.go(
                              SnaparaV2Routes.filmPreviewExport,
                            ),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 64,
                                  height: 92,
                                  child: SnaparaV2TimelineHero(height: 92),
                                ),
                                const SizedBox(width: SnaparaV2Space.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.v2FilmFortyEightWeek,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Text(
                                        'Jan 2026 to Dec 2026',
                                        style: TextStyle(
                                          color: SnaparaV2Colors.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${s.v2ReviewDurationLabel}: ${s.v2FilmDuration20s}',
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        '${s.v2FilmStatusLabel}: ${s.v2FilmStatusReady}',
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.limeSoft,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ArchiveSearchConsistencyChapter,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    '68%',
                                    style: TextStyle(
                                      color: SnaparaV2Colors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                s.v2FilmStatusDraft,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: SnaparaV2Radius.pill,
                                child: const LinearProgressIndicator(
                                  value: 0.68,
                                  minHeight: 4,
                                  backgroundColor:
                                      SnaparaV2Colors.surfaceElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    SnaparaV2Colors.lime,
                                  ),
                                ),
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
                                      s.v2TimelineChapterSleepRoutine,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.v2FilmCompletedNov,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      '${s.v2ReviewDurationLabel}: ${s.v2FilmDuration15s}',
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: SnaparaV2Colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              SnaparaV2Routes.createTransformationFilm,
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
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text(
                              s.v2MirrorCreateFilmAction,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _FilmLibraryBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilmLibraryBottomNav extends StatelessWidget {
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
