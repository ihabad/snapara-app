import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 12 — Snapara 2.0 Baseline Setup.
///
/// Optional starting point: `Add a first photo (Optional)` card, `Weight kg`
/// and `Height cm` inputs, `Your goal` radio list (`Build consistency`,
/// `Improve fitness`, `Maintain routine`), `Personal note (optional)` field,
/// full-width lime `Enter Snapara ->` CTA, and `Skip setup`.
class V2BaselineSetupScreen extends StatefulWidget {
  const V2BaselineSetupScreen({
    this.onComplete,
    super.key,
  });

  final VoidCallback? onComplete;

  @override
  State<V2BaselineSetupScreen> createState() => _V2BaselineSetupScreenState();
}

class _V2BaselineSetupScreenState extends State<V2BaselineSetupScreen> {
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _noteController = TextEditingController();
  String _selectedGoal = 'consistency';

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _finish(BuildContext context) {
    if (widget.onComplete != null) {
      widget.onComplete!();
    } else {
      context.go('/today');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final goals = [
      (
        id: 'consistency',
        icon: Icons.bar_chart_rounded,
        label: s.v2BaselineGoalConsistency,
      ),
      (
        id: 'fitness',
        icon: Icons.fitness_center_rounded,
        label: s.v2BaselineGoalFitness,
      ),
      (
        id: 'routine',
        icon: Icons.schedule_rounded,
        label: s.v2BaselineGoalRoutine,
      ),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(
        progress: 1.0,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(SnaparaV2Routes.connectHealth);
          }
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2BaselineTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.v2BaselineSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(vertical: SnaparaV2Space.xl),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: SnaparaV2Colors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: SnaparaV2Colors.hairline),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: SnaparaV2Colors.textPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.sm),
                Text(
                  s.v2BaselineAddFirstPhoto,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  s.v2BaselineOptional,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.v2BaselineWeightKg,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0.0',
                        hintStyle: TextStyle(color: SnaparaV2Colors.textMuted),
                        filled: true,
                        fillColor: SnaparaV2Colors.surfaceElevated,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                          borderSide: BorderSide(
                            color: SnaparaV2Colors.hairline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                          borderSide: BorderSide(color: SnaparaV2Colors.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SnaparaV2Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.v2BaselineHeightCm,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _heightController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(color: SnaparaV2Colors.textMuted),
                        filled: true,
                        fillColor: SnaparaV2Colors.surfaceElevated,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                          borderSide: BorderSide(
                            color: SnaparaV2Colors.hairline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                          borderSide: BorderSide(color: SnaparaV2Colors.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2BaselineYourGoal,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xs + 2),
          for (var i = 0; i < goals.length; i++) ...[
            _GoalRadioTile(
              icon: goals[i].icon,
              label: goals[i].label,
              selected: _selectedGoal == goals[i].id,
              onTap: () => setState(() => _selectedGoal = goals[i].id),
            ),
            if (i < goals.length - 1) const SizedBox(height: SnaparaV2Space.xs),
          ],
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2BaselinePersonalNote,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _noteController,
            maxLines: 2,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              hintText: s.v2BaselineNoteHint,
              hintStyle: const TextStyle(color: SnaparaV2Colors.textMuted),
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.all(12),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.lime),
              ),
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2BaselineEnterSnapara,
            icon: Icons.arrow_forward_rounded,
            onPressed: () => _finish(context),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _finish(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2BaselineSkipSetup),
          ),
        ],
      ),
    );
  }
}

class _GoalRadioTile extends StatelessWidget {
  const _GoalRadioTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaV2Radius.control,
        side: BorderSide(
          color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaV2Space.md,
            vertical: SnaparaV2Space.sm + 3,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? SnaparaV2Colors.onLime
                    : SnaparaV2Colors.textSecondary,
              ),
              const SizedBox(width: SnaparaV2Space.sm + 2),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? SnaparaV2Colors.onLime
                        : SnaparaV2Colors.textPrimary,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: selected
                    ? SnaparaV2Colors.onLime
                    : SnaparaV2Colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
