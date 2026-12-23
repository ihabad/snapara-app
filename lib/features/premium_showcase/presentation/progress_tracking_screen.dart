import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import 'snapara_dark_surface.dart';

/// Immutable view model for the minimalist Progress Tracking screen.
class ProgressTrackingSnapshot {
  const ProgressTrackingSnapshot({
    required this.weekLabel,
    required this.checkInsCompleted,
    required this.checkInsTarget,
    required this.weightDeltaLabel,
    required this.estimatedDailyKcal,
    required this.dailyAdherence,
    required this.recentEntries,
  });

  final String weekLabel;
  final int checkInsCompleted;
  final int checkInsTarget;
  final String weightDeltaLabel;
  final int estimatedDailyKcal;
  final List<double> dailyAdherence;
  final List<ProgressMilestoneEntry> recentEntries;
}

class ProgressMilestoneEntry {
  const ProgressMilestoneEntry({
    required this.dateLabel,
    required this.title,
    required this.metric,
  });

  final String dateLabel;
  final String title;
  final String metric;
}

/// Clean Apple-inspired dark Progress Tracking screen.
class ProgressTrackingScreen extends StatelessWidget {
  const ProgressTrackingScreen({
    required this.snapshot,
    this.onLogCheckIn,
    super.key,
  });

  final ProgressTrackingSnapshot snapshot;
  final VoidCallback? onLogCheckIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaDarkPalette.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaSpace.pageMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.gutter,
                vertical: SnaparaSpace.lg,
              ),
              children: [
                Text(
                  snapshot.weekLabel.toUpperCase(),
                  style: const TextStyle(
                    color: SnaparaDarkPalette.limeSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.xs),
                const Text(
                  'Progress',
                  style: TextStyle(
                    color: SnaparaDarkPalette.inkPrimary,
                    fontSize: 34,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.xl),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Check-ins',
                        value:
                            '${snapshot.checkInsCompleted}/${snapshot.checkInsTarget}',
                        highlight: true,
                      ),
                    ),
                    const SizedBox(width: SnaparaSpace.md),
                    Expanded(
                      child: _MetricCard(
                        label: 'Weight trend',
                        value: snapshot.weightDeltaLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaGlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '7-day consistency',
                            style: TextStyle(
                              color: SnaparaDarkPalette.inkPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.15,
                            ),
                          ),
                          Text(
                            '~${snapshot.estimatedDailyKcal} kcal/day est.',
                            style: const TextStyle(
                              color: SnaparaDarkPalette.inkSecondary,
                              fontSize: 13,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.lg),
                      SizedBox(
                        height: 88,
                        child: _AdherenceBars(values: snapshot.dailyAdherence),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaGlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recent log',
                        style: TextStyle(
                          color: SnaparaDarkPalette.inkPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.15,
                        ),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      for (var i = 0; i < snapshot.recentEntries.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            color: SnaparaDarkPalette.hairline,
                            height: SnaparaSpace.lg,
                          ),
                        _MilestoneRow(entry: snapshot.recentEntries[i]),
                      ],
                    ],
                  ),
                ),
                if (onLogCheckIn != null) ...[
                  const SizedBox(height: SnaparaSpace.lg),
                  SizedBox(
                    height: SnaparaSpace.minTarget,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: SnaparaDarkPalette.limePrimary,
                        foregroundColor: SnaparaDarkPalette.canvas,
                        shape: const RoundedRectangleBorder(
                          borderRadius: SnaparaShape.control,
                        ),
                      ),
                      onPressed: onLogCheckIn,
                      child: const Text(
                        'Log today’s check-in',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                const SnaparaComplianceNotice(
                  message:
                      'Nutritional figures and trend metrics are informational estimates only, not medical advice or guaranteed outcomes.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassPanel(
      accentBorder: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: SnaparaDarkPalette.inkSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          Text(
            value,
            style: TextStyle(
              color: highlight
                  ? SnaparaDarkPalette.limePrimary
                  : SnaparaDarkPalette.inkPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdherenceBars extends StatelessWidget {
  const _AdherenceBars({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final count = values.length < 7 ? values.length : 7;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: values[i].clamp(0.08, 1.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: values[i] >= 0.75
                                ? SnaparaDarkPalette.limePrimary
                                : SnaparaDarkPalette.limeSoft.withValues(
                                    alpha: 0.45,
                                  ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(6),
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.xs),
                  Text(
                    days[i],
                    style: const TextStyle(
                      color: SnaparaDarkPalette.inkMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.entry});

  final ProgressMilestoneEntry entry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                style: const TextStyle(
                  color: SnaparaDarkPalette.inkPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.dateLabel,
                style: const TextStyle(
                  color: SnaparaDarkPalette.inkMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          entry.metric,
          style: const TextStyle(
            color: SnaparaDarkPalette.limeSoft,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
