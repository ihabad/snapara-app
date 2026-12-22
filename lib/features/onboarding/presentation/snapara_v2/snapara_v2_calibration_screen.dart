import 'package:material_ui/material_ui.dart';

import '../../../premium_showcase/presentation/snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 03: Calibration (Step 2 of 3).
/// Height, Weight, and Activity Baseline sliders with live numeric readouts,
/// step progress dots, and "CONTINUE TO SECURITY" CTA.
class SnaparaV2CalibrationScreen extends StatelessWidget {
  const SnaparaV2CalibrationScreen({
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.onHeightChanged,
    required this.onWeightChanged,
    required this.onActivityChanged,
    required this.onContinue,
    required this.onBack,
    super.key,
  });

  final double heightCm;
  final double weightKg;
  final int activityLevel; // 0..4
  final ValueChanged<double> onHeightChanged;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<int> onActivityChanged;
  final VoidCallback onContinue;
  final VoidCallback onBack;

  static const _activityLabels = [
    'Sedentary · Desk-based',
    'Light · 1–2 days/wk',
    'Moderate · 3–4 days/wk',
    'Active · 5–6 days/wk',
    'Athlete · Daily training',
  ];

  String _formatFeetInches(double cm) {
    final totalInches = (cm / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return "$feet'$inches\"";
  }

  String _formatPounds(double kg) => '${(kg * 2.20462).toStringAsFixed(1)} lbs';

  @override
  Widget build(BuildContext context) {
    final clampedActivity = activityLevel.clamp(0, _activityLabels.length - 1);

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: SnaparaTokens.textPrimary,
          ),
          onPressed: onBack,
        ),
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Step 2 of 3',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textMuted,
              ),
            ),
            Text(
              'Baseline Calibration',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Establish Your Baseline',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Essential inputs for volumetric modeling',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              _CalibrationSliderCard(
                label: 'Height',
                primaryValue: '${heightCm.round()} cm',
                secondaryValue: _formatFeetInches(heightCm),
                value: heightCm.clamp(140, 215),
                min: 140,
                max: 215,
                onChanged: onHeightChanged,
              ),
              const SizedBox(height: 14),
              _CalibrationSliderCard(
                label: 'Weight',
                primaryValue: '${weightKg.toStringAsFixed(1)} kg',
                secondaryValue: _formatPounds(weightKg),
                value: weightKg.clamp(40, 160),
                min: 40,
                max: 160,
                onChanged: onWeightChanged,
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Activity Baseline',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _activityLabels[clampedActivity],
                      style: const TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SliderTheme(
                      data: _limeSliderTheme(context),
                      child: Slider(
                        value: clampedActivity.toDouble(),
                        min: 0,
                        max: 4,
                        divisions: 4,
                        onChanged: (v) => onActivityChanged(v.round()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StepDot(active: false),
                  SizedBox(width: 8),
                  _StepDot(active: true),
                  SizedBox(width: 8),
                  _StepDot(active: false),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onContinue,
                  child: const Text(
                    'CONTINUE TO SECURITY',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalibrationSliderCard extends StatelessWidget {
  const _CalibrationSliderCard({
    required this.label,
    required this.primaryValue,
    required this.secondaryValue,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String primaryValue;
  final String secondaryValue;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    primaryValue,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: SnaparaTokens.accentLime,
                    ),
                  ),
                  Text(
                    secondaryValue,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: _limeSliderTheme(context),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

SliderThemeData _limeSliderTheme(BuildContext context) {
  return SliderTheme.of(context).copyWith(
    activeTrackColor: SnaparaTokens.accentLime,
    inactiveTrackColor: SnaparaTokens.surfaceBase,
    thumbColor: SnaparaTokens.accentLime,
    overlayColor: SnaparaTokens.accentLime.withValues(alpha: 0.18),
    trackHeight: 4,
  );
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: active ? 18 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: active ? SnaparaTokens.accentLime : SnaparaTokens.textMuted,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
