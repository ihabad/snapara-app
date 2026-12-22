import 'package:material_ui/material_ui.dart';

import 'snapara_account_vault_screen.dart';
import 'snapara_capture_studio_screen.dart';
import 'snapara_dashboard_screen.dart';
import 'snapara_nutrition_habits_screen.dart';
import 'snapara_onboarding_consent_screen.dart';
import 'snapara_paywall_screen.dart';

/// Standalone preview/navigation shell for switching between all 6 Snapara
/// premium showcase screens on a device or emulator.
class SnaparaShowcaseShell extends StatefulWidget {
  const SnaparaShowcaseShell({this.initialIndex = 0, super.key});

  final int initialIndex;

  @override
  State<SnaparaShowcaseShell> createState() => _SnaparaShowcaseShellState();
}

class _SnaparaShowcaseShellState extends State<SnaparaShowcaseShell> {
  static const _tabs = [
    (label: 'Dashboard', icon: Icons.dashboard_outlined),
    (label: 'Onboarding', icon: Icons.verified_user_outlined),
    (label: 'Capture', icon: Icons.center_focus_strong_outlined),
    (label: 'Nutrition', icon: Icons.restaurant_outlined),
    (label: 'Paywall', icon: Icons.workspace_premium_outlined),
    (label: 'Vault', icon: Icons.lock_outline),
  ];

  late int _index = widget.initialIndex.clamp(0, _tabs.length - 1);

  Widget _buildScreen(int index) => switch (index) {
    0 => const SnaparaDashboardScreen(),
    1 => const SnaparaOnboardingConsentScreen(),
    2 => const SnaparaCaptureStudioScreen(),
    3 => const SnaparaNutritionHabitsScreen(),
    4 => const SnaparaPaywallScreen(),
    _ => const SnaparaAccountVaultScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: _buildScreen(_index),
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
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _index = i),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: i == _index
                              ? SnaparaTokens.accentLime
                              : SnaparaTokens.surfaceCard,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: i == _index
                                ? SnaparaTokens.accentLime
                                : SnaparaTokens.borderHairline,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _tabs[i].icon,
                              size: 16,
                              color: i == _index
                                  ? SnaparaTokens.bgPure
                                  : SnaparaTokens.accentSoft,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _tabs[i].label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: i == _index
                                      ? SnaparaTokens.bgPure
                                      : SnaparaTokens.textPrimary,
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
