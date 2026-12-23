import 'package:material_ui/material_ui.dart';

import '../../../premium_showcase/presentation/snapara_dashboard_screen.dart';

enum SnaparaV2PrimaryGoal {
  bodyComposition,
  metabolicEnergy,
  longevityHabits,
}

/// Snapara 2.0 — Screen 02: Goal Selection (Step 1 of 3).
/// 3 selectable dark glass cards (Body Composition, Metabolic Energy,
/// Longevity Habits) with lime-green active border, step indicator,
/// and "CONTINUE" CTA.
class SnaparaV2GoalSelectionScreen extends StatelessWidget {
  const SnaparaV2GoalSelectionScreen({
    required this.selectedGoal,
    required this.onSelectGoal,
    required this.onContinue,
    required this.onBack,
    super.key,
  });

  final SnaparaV2PrimaryGoal selectedGoal;
  final ValueChanged<SnaparaV2PrimaryGoal> onSelectGoal;
  final VoidCallback onContinue;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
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
              'Step 1 of 3',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textMuted,
              ),
            ),
            Text(
              'Primary Focus',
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
              const _StepProgressBar(currentStep: 1, totalSteps: 3),
              const SizedBox(height: 22),
              const Text(
                'What is your primary focus?',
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
              const SizedBox(height: 20),
              _GoalGlassCard(
                icon: Icons.accessibility_new_rounded,
                title: 'Body Composition',
                subtitle: 'Track volume, lean mass, and postural symmetry',
                selected: selectedGoal == SnaparaV2PrimaryGoal.bodyComposition,
                onTap: () => onSelectGoal(SnaparaV2PrimaryGoal.bodyComposition),
              ),
              const SizedBox(height: 14),
              _GoalGlassCard(
                icon: Icons.monitor_heart_outlined,
                title: 'Metabolic Energy',
                subtitle: 'Monitor fuel ledger, macros, and metabolic response',
                selected: selectedGoal == SnaparaV2PrimaryGoal.metabolicEnergy,
                onTap: () => onSelectGoal(SnaparaV2PrimaryGoal.metabolicEnergy),
              ),
              const SizedBox(height: 14),
              _GoalGlassCard(
                icon: Icons.schedule_rounded,
                title: 'Longevity Habits',
                subtitle: 'Optimize sleep, posture, and daily health streaks',
                selected: selectedGoal == SnaparaV2PrimaryGoal.longevityHabits,
                onTap: () => onSelectGoal(SnaparaV2PrimaryGoal.longevityHabits),
              ),
              const SizedBox(height: 28),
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
                    'CONTINUE',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'You can customize metrics anytime in Workspace Settings',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalGlassCard extends StatelessWidget {
  const _GoalGlassCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? SnaparaTokens.accentLime
                  : SnaparaTokens.borderHairline,
              width: selected ? 1.6 : 1,
            ),
            color: selected
                ? SnaparaTokens.surfaceElevated
                : SnaparaTokens.surfaceCard,
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected
                      ? SnaparaTokens.accentLime.withValues(alpha: 0.14)
                      : SnaparaTokens.surfaceBase,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? SnaparaTokens.accentLime.withValues(alpha: 0.5)
                        : SnaparaTokens.borderHairline,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? SnaparaTokens.accentLime
                      : SnaparaTokens.accentSoft,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  const _StepProgressBar({
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= totalSteps; i++)
          Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == totalSteps ? 0 : 6),
              decoration: BoxDecoration(
                color: i <= currentStep
                    ? SnaparaTokens.accentLime
                    : SnaparaTokens.surfaceElevated,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
      ],
    );
  }
}
