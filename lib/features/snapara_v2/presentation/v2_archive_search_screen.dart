import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 23 — Snapara 2.0 Archive Search.
///
/// Header with existing `SNAPARA` logo/wordmark, `Search` + `Find anything in
/// your archive.`, count pill (`31`), search input, filter pills, `Recent`
/// list, `Browse by year` rows (`2026`, `2025`, `2024`), and confirmed 5-tab
/// bottom shell.
class V2ArchiveSearchScreen extends StatefulWidget {
  const V2ArchiveSearchScreen({super.key});

  @override
  State<V2ArchiveSearchScreen> createState() => _V2ArchiveSearchScreenState();
}

class _V2ArchiveSearchScreenState extends State<V2ArchiveSearchScreen> {
  final _queryController = TextEditingController();
  int _selectedFilter = 0;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final filters = [
      s.v2FilterAll,
      s.v2FilterPhotos,
      s.v2TabChapters,
      s.v2FilterRecords,
      s.v2FilterFilms,
    ];
    final recent = [
      (
        icon: Icons.bar_chart_rounded,
        title: s.v2ArchiveSearchConsistencyChapter,
        meta: 'Dec 2026',
      ),
      (
        icon: Icons.photo_outlined,
        title: s.v2ArchiveSearchFrontPhoto,
        meta: '23 Dec 2026',
      ),
      (
        icon: Icons.nightlight_outlined,
        title: s.v2ArchiveSearchSleepReport,
        meta: 'Nov 2026',
      ),
      (
        icon: Icons.movie_creation_outlined,
        title: s.v2ArchiveSearchJourneyFilm,
        meta: 'Dec 2026',
      ),
    ];

    final query = _queryController.text.trim().toLowerCase();
    final filteredRecent = query.isEmpty
        ? recent
        : recent.where((r) => r.title.toLowerCase().contains(query)).toList();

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
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: SnaparaV2Colors.surfaceElevated,
                                borderRadius: SnaparaV2Radius.pill,
                                border: Border.all(
                                  color: SnaparaV2Colors.hairline,
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '31',
                                  style: TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2ArchiveSearchTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2ArchiveSearchSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        TextField(
                          controller: _queryController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: s.v2ArchiveSearchHint,
                            hintStyle: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: SnaparaV2Colors.textMuted,
                            ),
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: const OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.lime,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var i = 0; i < filters.length; i++) ...[
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedFilter = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == _selectedFilter
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.surfaceElevated,
                                      borderRadius: SnaparaV2Radius.pill,
                                      border: Border.all(
                                        color: i == _selectedFilter
                                            ? SnaparaV2Colors.lime
                                            : SnaparaV2Colors.hairline,
                                      ),
                                    ),
                                    child: Text(
                                      filters[i],
                                      style: TextStyle(
                                        color: i == _selectedFilter
                                            ? SnaparaV2Colors.onLime
                                            : SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                if (i < filters.length - 1)
                                  const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.v2ArchiveSearchRecent,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              s.v2ArchiveSearchSeeAll,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        for (final item in filteredRecent) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: EdgeInsets.zero,
                            child: InkWell(
                              onTap: () => context.go(
                                SnaparaV2Routes.photoMetadataEdit,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SnaparaV2Space.md,
                                  vertical: SnaparaV2Space.sm + 2,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 17,
                                      color: SnaparaV2Colors.limeSoft,
                                    ),
                                    const SizedBox(width: SnaparaV2Space.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: const TextStyle(
                                              color:
                                                  SnaparaV2Colors.textPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            item.meta,
                                            style: const TextStyle(
                                              color: SnaparaV2Colors.textMuted,
                                              fontSize: 10,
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
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.xs + 2),
                        ],
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ArchiveSearchBrowseByYear,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final year in ['2026', '2025', '2024']) ...[
                                InkWell(
                                  onTap: () => context.go(
                                    SnaparaV2Routes.timelineArchive,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SnaparaV2Space.md,
                                      vertical: SnaparaV2Space.sm + 3,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            year,
                                            style: const TextStyle(
                                              color:
                                                  SnaparaV2Colors.textPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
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
                                ),
                                if (year != '2024')
                                  const Divider(
                                    height: 1,
                                    color: SnaparaV2Colors.hairline,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _SearchBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBottomNav extends StatelessWidget {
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
