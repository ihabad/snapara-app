import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';
import 'snapara_v2_ecosystem_flags.dart';

/// Snapara 2.0 — Screen 32: Tablet Workspace (12.9" landscape expanded).
/// Gated behind [SnaparaV2EcosystemFlags.tabletWorkspaceEnabled].
class SnaparaV2TabletWorkspaceScreen extends StatefulWidget {
  const SnaparaV2TabletWorkspaceScreen({
    this.flags = const SnaparaV2EcosystemFlags(),
    this.onBack,
    super.key,
  });

  final SnaparaV2EcosystemFlags flags;
  final VoidCallback? onBack;

  @override
  State<SnaparaV2TabletWorkspaceScreen> createState() =>
      _SnaparaV2TabletWorkspaceScreenState();
}

class _SnaparaV2TabletWorkspaceScreenState
    extends State<SnaparaV2TabletWorkspaceScreen> {
  int _selectedRail = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.flags.tabletWorkspaceEnabled) {
      return SnaparaV2FeatureGatedView(
        title: 'TABLET WORKSPACE',
        reason:
            'Expanded 12.9" landscape tablet workspace is gated off on phone-only builds.',
        onBack: widget.onBack,
      );
    }

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              backgroundColor: SnaparaTokens.surfaceBase,
              selectedIndex: _selectedRail,
              onDestinationSelected: (i) => setState(() => _selectedRail = i),
              selectedIconTheme: const IconThemeData(
                color: SnaparaTokens.accentLime,
              ),
              unselectedIconTheme: const IconThemeData(
                color: SnaparaTokens.textMuted,
              ),
              selectedLabelTextStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SnaparaTokens.accentLime,
              ),
              unselectedLabelTextStyle: const TextStyle(
                fontSize: 11,
                color: SnaparaTokens.textMuted,
              ),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  label: Text('Today'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.photo_camera_outlined),
                  label: Text('Capture'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.local_gas_station_outlined),
                  label: Text('Fuel'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.bar_chart_rounded),
                  label: Text('Reports'),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 3,
                      child: SnaparaGlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Baseline vs. 12-Week Target Simulation',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: SnaparaTokens.surfaceBase,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.accessibility_new_rounded,
                                        size: 96,
                                        color: SnaparaTokens.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: SnaparaTokens.surfaceElevated,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.accessibility_new_rounded,
                                        size: 96,
                                        color: SnaparaTokens.accentLime
                                            .withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      flex: 2,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _TabletMetricCard(
                              title: 'Bio-Score',
                              value: '92/100',
                            ),
                            SizedBox(height: 12),
                            _TabletMetricCard(
                              title: 'Postural Symmetry',
                              value: '+14%',
                            ),
                            SizedBox(height: 12),
                            _TabletMetricCard(
                              title: 'Lean Mass Trend',
                              value: '+4.2 kg',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabletMetricCard extends StatelessWidget {
  const _TabletMetricCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: SnaparaTokens.accentLime,
            ),
          ),
        ],
      ),
    );
  }
}
