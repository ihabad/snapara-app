import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 45 — Snapara 2.0 Fitness Dashboard.
///
/// Header with `SNAPARA` logo/wordmark, `Fitness` title, `Fitness Dashboard`
/// pill, `Demo archive` badge, `Week` / `Month` / `Year` selector, stat tiles,
/// `Training sessions` lime bar chart (`Mon`–`Sun`), source rows (`Apple
/// Health` · `Connected`, `Manual entries`), `View evidence ->` link, and
/// confirmed 5-tab bottom shell.
class V2FitnessDashboardScreen extends StatefulWidget {
  const V2FitnessDashboardScreen({super.key});

  @override
  State<V2FitnessDashboardScreen> createState() =>
      _V2FitnessDashboardScreenState();
}

class _V2FitnessDashboardScreenState extends State<V2FitnessDashboardScreen> {
  int _period = 0; // 0: Week, 1: Month, 2: Year

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final periods = [s.v2PeriodWeek, s.v2PeriodMonth, s.v2PeriodYear];
    const bars = [
      ('Mon', 0.85, true),
      ('Tue', 0.2, false),
      ('Wed', 0.7, true),
      ('Thu', 0.25, false),
      ('Fri', 1.0, true),
      ('Sat', 0.2, false),
      ('Sun', 0.55, true),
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
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  s.v2FitnessDashboardPill,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textSecondary,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.v2FitnessTitle,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.5,
                                ),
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
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  s.v2MirrorDemoArchiveBadge,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Row(
                          children: [
                            for (var i = 0; i < periods.length; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _period = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == _period
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.surfaceElevated,
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                    child: Text(
                                      periods[i],
                                      style: TextStyle(
                                        color: i == _period
                                            ? SnaparaV2Colors.onLime
                                            : SnaparaV2Colors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < periods.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                label: s.v2FitnessSessionsLabel,
                                value: '4',
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _StatTile(
                                label: s.v2FitnessActiveMinutes,
                                value: '186',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                s.v2FitnessTrainingSessions,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.md),
                              SizedBox(
                                height: 74,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final bar in bars)
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Expanded(
                                              child: Align(
                                                alignment:
                                                    Alignment.bottomCenter,
                                                child: FractionallySizedBox(
                                                  heightFactor: bar.$2,
                                                  widthFactor: 0.48,
                                                  child: DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      color: bar.$3
                                                          ? SnaparaV2Colors.lime
                                                          : SnaparaV2Colors
                                                                .surfaceElevated,
                                                      borderRadius:
                                                          const BorderRadius.vertical(
                                                            top:
                                                                Radius.circular(
                                                                  4,
                                                                ),
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              bar.$1,
                                              style: const TextStyle(
                                                color:
                                                    SnaparaV2Colors.textMuted,
                                                fontSize: 9,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                label: s.v2WeeklySleepAverage,
                                value: '7h 12m',
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _StatTile(
                                label: s.v2FitnessWeightLatest,
                                value: '78.4 kg',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              InkWell(
                                onTap: () => context.go(
                                  SnaparaV2Routes.wearableConnection,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SnaparaV2Space.md,
                                    vertical: SnaparaV2Space.sm + 2,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          s.v2ConnectHealthAppleHealth,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        s.v2HealthDetailConnected,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.limeSoft,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              InkWell(
                                onTap: () =>
                                    context.go(SnaparaV2Routes.manualEntry),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SnaparaV2Space.md,
                                    vertical: SnaparaV2Space.sm + 2,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          s.v2FitnessManualEntries,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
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
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton.icon(
                          onPressed: () =>
                              context.go(SnaparaV2Routes.evidenceAnswer),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textPrimary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                          ),
                          iconAlignment: IconAlignment.end,
                          label: Text(s.v2ActiveChapterViewEvidence),
                        ),
                      ],
                    ),
                  ),
                ),
                const _Part12BottomNav(activeTab: SnaparaV2Tab.mirror),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2Card(
      color: SnaparaV2Colors.surface,
      padding: const EdgeInsets.all(SnaparaV2Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Part12BottomNav extends StatelessWidget {
  const _Part12BottomNav({required this.activeTab});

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
