import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 22 — Snapara 2.0 Capture History.
///
/// Header `< Capture history` + `Demo archive`, pose filter pills (`All`,
/// `Front`, `Side`, `Back`), month-grouped rows (`Dec 2026`, `Nov 2026`),
/// `Compare selected` button, and confirmed 5-tab bottom shell.
class V2CaptureHistoryScreen extends StatefulWidget {
  const V2CaptureHistoryScreen({super.key});

  @override
  State<V2CaptureHistoryScreen> createState() => _V2CaptureHistoryScreenState();
}

class _V2CaptureHistoryScreenState extends State<V2CaptureHistoryScreen> {
  int _poseFilter = 0; // 0: All, 1: Front, 2: Side, 3: Back

  static const _decItems = [
    (date: '23 Dec', poseIndex: 1),
    (date: '20 Dec', poseIndex: 1),
    (date: '16 Dec', poseIndex: 2),
  ];

  static const _novItems = [
    (date: '30 Nov', poseIndex: 1),
    (date: '23 Nov', poseIndex: 3),
    (date: '16 Nov', poseIndex: 1),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final poses = [
      s.v2FilterAll,
      s.v2CaptureFrameFront,
      s.v2CaptureFrameSide,
      s.v2CaptureFrameBack,
    ];

    List<({String date, int poseIndex})> filter(
      List<({String date, int poseIndex})> list,
    ) {
      if (_poseFilter == 0) return list;
      return list.where((e) => e.poseIndex == _poseFilter).toList();
    }

    final decVisible = filter(_decItems);
    final novVisible = filter(_novItems);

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
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.timelineArchive);
                          }
                        },
                      ),
                      const SizedBox(width: SnaparaV2Space.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.v2CaptureHistoryTitle,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            s.v2MirrorDemoArchiveBadge,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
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
                            for (var i = 0; i < poses.length; i++) ...[
                              GestureDetector(
                                onTap: () => setState(() => _poseFilter = i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == _poseFilter
                                        ? SnaparaV2Colors.lime
                                        : SnaparaV2Colors.surfaceElevated,
                                    borderRadius: SnaparaV2Radius.pill,
                                    border: Border.all(
                                      color: i == _poseFilter
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.hairline,
                                    ),
                                  ),
                                  child: Text(
                                    poses[i],
                                    style: TextStyle(
                                      color: i == _poseFilter
                                          ? SnaparaV2Colors.onLime
                                          : SnaparaV2Colors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              if (i < poses.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        if (decVisible.isNotEmpty) ...[
                          const SizedBox(height: SnaparaV2Space.md),
                          const Text(
                            'Dec 2026',
                            style: TextStyle(
                              color: SnaparaV2Colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.sm),
                          for (final item in decVisible) ...[
                            _HistoryRowCard(
                              date: item.date,
                              poseLabel: poses[item.poseIndex],
                              onTap: () =>
                                  context.go(SnaparaV2Routes.photoMetadataEdit),
                            ),
                            const SizedBox(height: SnaparaV2Space.xs + 2),
                          ],
                        ],
                        if (novVisible.isNotEmpty) ...[
                          const SizedBox(height: SnaparaV2Space.md),
                          const Text(
                            'Nov 2026',
                            style: TextStyle(
                              color: SnaparaV2Colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.sm),
                          for (final item in novVisible) ...[
                            _HistoryRowCard(
                              date: item.date,
                              poseLabel: poses[item.poseIndex],
                              onTap: () =>
                                  context.go(SnaparaV2Routes.photoMetadataEdit),
                            ),
                            const SizedBox(height: SnaparaV2Space.xs + 2),
                          ],
                        ],
                        const SizedBox(height: SnaparaV2Space.md),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              SnaparaV2Routes.compareDatePicker,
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
                            icon: const Icon(Icons.compare_outlined, size: 16),
                            label: Text(
                              s.v2CaptureHistoryCompareSelected,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _HistoryBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryRowCard extends StatelessWidget {
  const _HistoryRowCard({
    required this.date,
    required this.poseLabel,
    required this.onTap,
  });

  final String date;
  final String poseLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2Card(
      color: SnaparaV2Colors.surface,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SnaparaV2Space.sm + 2),
          child: Row(
            children: [
              const SizedBox(
                width: 50,
                height: 36,
                child: SnaparaV2TimelineHero(height: 36),
              ),
              const SizedBox(width: SnaparaV2Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      poseLabel,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: SnaparaV2Colors.limeSoft,
              ),
              const SizedBox(width: 6),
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

class _HistoryBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.capture
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.capture
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.capture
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
