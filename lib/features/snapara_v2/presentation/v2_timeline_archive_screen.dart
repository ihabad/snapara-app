import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 21 — Snapara 2.0 Timeline Archive.
///
/// Header `Timeline` + `Your archive through time.` + year selector (`2026`),
/// filter chips (`All`, `Photos`, `Records`, `Chapters`, `Films`),
/// chronological sections (`Dec 2026`, `Nov 2026`, `Oct 2026`), and confirmed
/// 5-tab bottom shell.
class V2TimelineArchiveScreen extends StatefulWidget {
  const V2TimelineArchiveScreen({super.key});

  @override
  State<V2TimelineArchiveScreen> createState() =>
      _V2TimelineArchiveScreenState();
}

class _V2TimelineArchiveScreenState extends State<V2TimelineArchiveScreen> {
  int _selectedFilter = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final filters = [
      s.v2FilterAll,
      s.v2FilterPhotos,
      s.v2FilterRecords,
      s.v2TabChapters,
      s.v2FilterFilms,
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
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.v2TimelineTitle,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  Text(
                                    s.v2TimelineSubtitle,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '2026',
                                      style: TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 14,
                                      color: SnaparaV2Colors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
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
                                      horizontal: 12,
                                      vertical: 6,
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
                        const SizedBox(height: SnaparaV2Space.lg),
                        const _MonthDotHeader(label: 'Dec 2026'),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            for (var i = 0; i < 3; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => context.go(
                                    SnaparaV2Routes.captureHistory,
                                  ),
                                  child: const SnaparaV2TimelineHero(
                                    height: 68,
                                  ),
                                ),
                              ),
                              if (i < 2) const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        _TimelineEntryCard(
                          icon: Icons.monitor_weight_outlined,
                          title: s.v2TimelineWeightRecorded,
                          subtitle: '78.4 kg',
                          onTap: () =>
                              context.go(SnaparaV2Routes.captureHistory),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        const _MonthDotHeader(label: 'Nov 2026'),
                        const SizedBox(height: SnaparaV2Space.sm),
                        _TimelineEntryCard(
                          icon: Icons.nightlight_outlined,
                          title: s.v2TimelineChapterSleepRoutine,
                          subtitle: s.v2TimelineCompleted,
                          accentSubtitle: true,
                          onTap: () =>
                              context.go(SnaparaV2Routes.archiveSearch),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        const _MonthDotHeader(label: 'Oct 2026'),
                        const SizedBox(height: SnaparaV2Space.sm),
                        const Row(
                          children: [
                            Expanded(child: SnaparaV2TimelineHero(height: 68)),
                            SizedBox(width: 6),
                            Expanded(child: SnaparaV2TimelineHero(height: 68)),
                            Spacer(),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        _TimelineEntryCard(
                          icon: Icons.bar_chart_rounded,
                          title: s.v2TimelineSessionsRecorded,
                          subtitle: s.v2MirrorRecordedStatus,
                          onTap: () =>
                              context.go(SnaparaV2Routes.archiveSearch),
                        ),
                      ],
                    ),
                  ),
                ),
                const _Part06BottomNav(activeTab: SnaparaV2Tab.mirror),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthDotHeader extends StatelessWidget {
  const _MonthDotHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: SnaparaV2Colors.lime,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  const _TimelineEntryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accentSubtitle = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool accentSubtitle;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2Card(
      color: SnaparaV2Colors.surface,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaV2Space.md,
            vertical: SnaparaV2Space.sm + 4,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: SnaparaV2Colors.limeSoft),
              const SizedBox(width: SnaparaV2Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: accentSubtitle
                            ? SnaparaV2Colors.limeSoft
                            : SnaparaV2Colors.textMuted,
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
      ),
    );
  }
}

class _Part06BottomNav extends StatelessWidget {
  const _Part06BottomNav({required this.activeTab});

  final SnaparaV2Tab activeTab;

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
                  color: tab == activeTab
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == activeTab
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == activeTab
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
