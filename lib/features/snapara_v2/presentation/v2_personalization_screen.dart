import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 06 — Snapara 2.0 Personalization.
///
/// 2-column selectable card grid of focus areas with lime selection borders and
/// checkmarks, `Continue` CTA, and `Skip for now`.
class V2PersonalizationScreen extends StatefulWidget {
  const V2PersonalizationScreen({
    this.onContinue,
    super.key,
  });

  final ValueChanged<Set<String>>? onContinue;

  @override
  State<V2PersonalizationScreen> createState() =>
      _V2PersonalizationScreenState();
}

class _V2PersonalizationScreenState extends State<V2PersonalizationScreen> {
  final Set<String> _selected = {'transformation', 'consistency', 'photos'};

  void _toggle(String id) {
    setState(() {
      if (!_selected.add(id)) {
        _selected.remove(id);
      }
    });
  }

  void _proceed(BuildContext context, {bool skipped = false}) {
    if (widget.onContinue != null) {
      widget.onContinue!(skipped ? <String>{} : Set<String>.from(_selected));
    } else {
      context.go(SnaparaV2Routes.privacyIntro);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final options = [
      (
        id: 'fitness',
        icon: Icons.bar_chart_rounded,
        label: s.v2PersonalizationGoalFitness,
      ),
      (
        id: 'strength',
        icon: Icons.fitness_center_rounded,
        label: s.v2PersonalizationGoalStrength,
      ),
      (
        id: 'transformation',
        icon: Icons.auto_awesome_outlined,
        label: s.v2PersonalizationGoalTransformation,
      ),
      (
        id: 'consistency',
        icon: Icons.event_available_outlined,
        label: s.v2PersonalizationGoalConsistency,
      ),
      (
        id: 'nutrition',
        icon: Icons.eco_outlined,
        label: s.v2PersonalizationGoalNutrition,
      ),
      (
        id: 'photos',
        icon: Icons.photo_library_outlined,
        label: s.v2PersonalizationGoalPhotos,
      ),
      (
        id: 'sleep',
        icon: Icons.nightlight_outlined,
        label: s.v2PersonalizationGoalSleep,
      ),
      (
        id: 'routine',
        icon: Icons.schedule_rounded,
        label: s.v2PersonalizationGoalRoutine,
      ),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(
        progress: 0.35,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(SnaparaV2Routes.emailVerification);
          }
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2PersonalizationTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2PersonalizationSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: SnaparaV2Space.sm + 2,
              crossAxisSpacing: SnaparaV2Space.sm + 2,
              childAspectRatio: 1.48,
            ),
            itemBuilder: (context, index) {
              final item = options[index];
              final isSelected = _selected.contains(item.id);
              return _GoalOptionCard(
                icon: item.icon,
                label: item.label,
                selected: isSelected,
                onTap: () => _toggle(item.id),
              );
            },
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2CreateAccountSubmit,
            onPressed: () => _proceed(context),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _proceed(context, skipped: true),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2PersonalizationSkip),
          ),
        ],
      ),
    );
  }
}

class _GoalOptionCard extends StatelessWidget {
  const _GoalOptionCard({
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
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? SnaparaV2Colors.surfaceElevated
            : SnaparaV2Colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaV2Radius.control,
          side: BorderSide(
            color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
            width: selected ? 1.2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected
                          ? SnaparaV2Colors.lime
                          : SnaparaV2Colors.textSecondary,
                    ),
                    if (selected)
                      Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: SnaparaV2Colors.lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: SnaparaV2Colors.onLime,
                        ),
                      ),
                  ],
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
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
