import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

/// Daily meal/macro entry summary, habit streaks, and clear separation between
/// user-logged inputs and AI nutritional estimates.
class SnaparaNutritionHabitsScreen extends StatefulWidget {
  const SnaparaNutritionHabitsScreen({super.key});

  @override
  State<SnaparaNutritionHabitsScreen> createState() =>
      _SnaparaNutritionHabitsScreenState();
}

class _SnaparaNutritionHabitsScreenState
    extends State<SnaparaNutritionHabitsScreen> {
  bool _hydrationLogged = true;
  bool _proteinTargetLogged = false;

  @override
  Widget build(BuildContext context) {
    final completedHabits =
        (_hydrationLogged ? 1 : 0) + (_proteinTargetLogged ? 1 : 0);

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Nutrition & Habits',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LOGGED INPUTS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: SnaparaTokens.accentLime,
                  ),
                ),
                const SizedBox(height: 8),
                const _MacroRow(label: 'Meals Logged Today', value: '3 entries'),
                const Divider(color: SnaparaTokens.borderHairline, height: 20),
                const _MacroRow(label: 'Water Logged', value: '2.4 L'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI NUTRITIONAL ESTIMATES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: SnaparaTokens.accentSoft,
                  ),
                ),
                const SizedBox(height: 8),
                const _MacroRow(label: 'Estimated Energy', value: '~2,080 kcal'),
                const Divider(color: SnaparaTokens.borderHairline, height: 20),
                const _MacroRow(
                  label: 'Estimated Macros',
                  value: 'P 155g • C 210g • F 64g',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Nutritional estimates are approximate AI calculations derived from your logged inputs—not medical advice, clinical nutrition prescriptions, or guaranteed outcomes. Operated by Flashframe Management LLC.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Habit Streaks',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '$completedHabits/2 today • 9-day streak',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: SnaparaTokens.bgPure,
                        activeTrackColor: SnaparaTokens.accentLime,
                        title: const Text(
                          'Daily hydration logged',
                          style: TextStyle(
                            fontSize: 14,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        value: _hydrationLogged,
                        onChanged: (v) => setState(() => _hydrationLogged = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: SnaparaTokens.bgPure,
                        activeTrackColor: SnaparaTokens.accentLime,
                        title: const Text(
                          'Protein check-in logged',
                          style: TextStyle(
                            fontSize: 14,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        value: _proteinTargetLogged,
                        onChanged: (v) =>
                            setState(() => _proteinTargetLogged = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: SnaparaTokens.textMuted,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}
