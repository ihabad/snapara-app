import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 17 — Snapara 2.0 Mirror Home.
///
/// Header with `SNAPARA` logo/wordmark, `Mirror` title, `Demo archive` badge,
/// hero 5-figure timeline frame with capture tag, horizontal timeline scrubber
/// (`2024`, `2025`, `2026`), metric chips (`Weight`, `Activity`, `Sleep`),
/// summary row, `Compare` / `Create film` actions, and confirmed 5-tab shell.
class V2MirrorHomeScreen extends StatefulWidget {
  const V2MirrorHomeScreen({
    this.onTabSelected,
    super.key,
  });

  final ValueChanged<SnaparaV2Tab>? onTabSelected;

  @override
  State<V2MirrorHomeScreen> createState() => _V2MirrorHomeScreenState();
}

class _V2MirrorHomeScreenState extends State<V2MirrorHomeScreen> {
  double _timelineValue = 1.0;
  int _selectedMetric = 1; // 0: Weight, 1: Activity, 2: Sleep

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final metrics = [
      (Icons.monitor_weight_outlined, s.v2ConnectHealthWeight),
      (Icons.directions_run_rounded, s.v2ConnectHealthActivity),
      (Icons.nightlight_outlined, s.v2ConnectHealthSleep),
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
                            const Spacer(),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: SnaparaV2Colors.surfaceElevated,
                                borderRadius: SnaparaV2Radius.pill,
                                border: Border.all(
                                  color: SnaparaV2Colors.hairline,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                child: Text(
                                  s.v2MirrorDemoArchiveBadge,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textSecondary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2TabMirror,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        GestureDetector(
                          onTap: () => context.go(SnaparaV2Routes.photoDetail),
                          child: SnaparaV2TimelineHero(
                            height: 190,
                            caption: s.v2MirrorCaptureTag,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: SnaparaV2Colors.lime,
                            inactiveTrackColor: SnaparaV2Colors.surfaceElevated,
                            thumbColor: SnaparaV2Colors.lime,
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: SliderComponentShape.noOverlay,
                          ),
                          child: Slider(
                            value: _timelineValue,
                            onChanged: (v) =>
                                setState(() => _timelineValue = v),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '2024',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                '2025',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                '2026',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            for (var i = 0; i < metrics.length; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedMetric = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == _selectedMetric
                                          ? SnaparaV2Colors.surfaceElevated
                                          : SnaparaV2Colors.surface,
                                      borderRadius: SnaparaV2Radius.pill,
                                      border: Border.all(
                                        color: i == _selectedMetric
                                            ? SnaparaV2Colors.lime
                                            : SnaparaV2Colors.hairline,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          metrics[i].$1,
                                          size: 13,
                                          color: i == _selectedMetric
                                              ? SnaparaV2Colors.lime
                                              : SnaparaV2Colors.textSecondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          metrics[i].$2,
                                          style: TextStyle(
                                            color: i == _selectedMetric
                                                ? SnaparaV2Colors.textPrimary
                                                : SnaparaV2Colors.textSecondary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (i < metrics.length - 1)
                                const SizedBox(width: SnaparaV2Space.sm),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md + 2,
                            vertical: SnaparaV2Space.md,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.bar_chart_rounded,
                                size: 18,
                                color: SnaparaV2Colors.limeSoft,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${s.v2ConnectHealthActivity} · ${s.v2MirrorRecordedStatus}',
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.v2MirrorSessionsCount,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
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
                                child: OutlinedButton.icon(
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
                                  icon: const Icon(
                                    Icons.compare_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    s.v2MirrorCompareAction,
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
                _MirrorBottomNav(
                  onTabSelected: widget.onTabSelected,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MirrorBottomNav extends StatelessWidget {
  const _MirrorBottomNav({this.onTabSelected});

  final ValueChanged<SnaparaV2Tab>? onTabSelected;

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
            InkWell(
              onTap: () => onTabSelected?.call(tab),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Column(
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
              ),
            ),
        ],
      ),
    );
  }
}
