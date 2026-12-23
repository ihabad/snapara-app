import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';
import 'snapara_v2_ai_capture_screen.dart';
import 'snapara_v2_fuel_ledger_screen.dart';
import 'snapara_v2_habits_lifestyle_screen.dart';
import 'snapara_v2_simulation_results_screen.dart';
import 'snapara_v2_today_home_screen.dart';

/// Snapara 2.0 — Part 2 Core Daily Loop 4-tab shell
/// (Today, Capture, Fuel, Progress) connecting Screens 06–10.
class SnaparaV2DailyLoopShell extends StatefulWidget {
  const SnaparaV2DailyLoopShell({
    this.initialIndex = 0,
    this.onOpenPro,
    super.key,
  });

  final int initialIndex;
  final VoidCallback? onOpenPro;

  @override
  State<SnaparaV2DailyLoopShell> createState() =>
      _SnaparaV2DailyLoopShellState();
}

class _SnaparaV2DailyLoopShellState extends State<SnaparaV2DailyLoopShell> {
  static const _tabs = [
    (label: 'Today', icon: Icons.calendar_today_outlined),
    (label: 'Capture', icon: Icons.photo_camera_outlined),
    (label: 'Fuel', icon: Icons.local_gas_station_outlined),
    (label: 'Progress', icon: Icons.bar_chart_rounded),
  ];

  late int _index = widget.initialIndex.clamp(0, _tabs.length - 1);
  bool _showSimulationResults = false;

  Widget _buildBody() {
    if (_index == 1 && _showSimulationResults) {
      return SnaparaV2SimulationResultsScreen(
        onBack: () => setState(() => _showSimulationResults = false),
        onSaveToVault: () {},
      );
    }

    return switch (_index) {
      0 => SnaparaV2TodayHomeScreen(
        onStartCheckIn: () => setState(() {
          _index = 1;
          _showSimulationResults = false;
        }),
        onOpenHabits: () => setState(() => _index = 3),
        onOpenFuel: () => setState(() => _index = 2),
        onOpenPro: widget.onOpenPro,
      ),
      1 => SnaparaV2AiCaptureScreen(
        onBack: () => setState(() => _index = 0),
        onCaptureComplete: () => setState(() => _showSimulationResults = true),
      ),
      2 => SnaparaV2FuelLedgerScreen(
        onBack: () => setState(() => _index = 0),
        onScanOrLogMeal: () {},
      ),
      _ => SnaparaV2HabitsLifestyleScreen(
        onBack: () => setState(() => _index = 0),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: _buildBody(),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: SnaparaTokens.surfaceBase,
          border: Border(
            top: BorderSide(color: SnaparaTokens.borderHairline),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() {
                        _index = i;
                        if (i != 1) _showSimulationResults = false;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _tabs[i].icon,
                              size: 20,
                              color: i == _index
                                  ? SnaparaTokens.accentLime
                                  : SnaparaTokens.textMuted,
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _tabs[i].label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == _index
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i == _index
                                      ? SnaparaTokens.accentLime
                                      : SnaparaTokens.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
