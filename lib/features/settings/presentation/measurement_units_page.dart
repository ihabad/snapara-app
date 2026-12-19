import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import '../domain/app_preferences.dart';
import 'preferences_controller.dart';

/// Screen 57 (Settings 04) — Measurement Units (`Metric`: kg, cm, km, L vs.
/// `Imperial`: lb, ft/in, mi, fl oz) without altering underlying recorded data.
class MeasurementUnitsPage extends StatelessWidget {
  const MeasurementUnitsPage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final system = preferences.measurementSystem;
        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/profile');
                      }
                    },
                  ),
                  title: s.settingsMeasurementUnitsRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              _UnitSystemCard(
                title: s.unitsMetricTitle,
                summary: s.unitsMetricSummary,
                selected: system == MeasurementSystem.metric,
                onTap: () =>
                    preferences.setMeasurementSystem(MeasurementSystem.metric),
              ),
              const SizedBox(height: SnaparaSpace.md),
              _UnitSystemCard(
                title: s.unitsImperialTitle,
                summary: s.unitsImperialSummary,
                selected: system == MeasurementSystem.imperial,
                onTap: () => preferences.setMeasurementSystem(
                  MeasurementSystem.imperial,
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.weightUnitLabel, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.xs),
                    SnaparaSegments<WeightUnit>(
                      choices: const {WeightUnit.kg: 'kg', WeightUnit.lb: 'lb'},
                      value: preferences.weightUnit == WeightUnit.kg
                          ? WeightUnit.kg
                          : WeightUnit.lb,
                      onChanged: preferences.setWeightUnit,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    Text(s.unitsHeightTitle, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.xs),
                    SnaparaSegments<LengthUnit>(
                      choices: const {
                        LengthUnit.cm: 'cm',
                        LengthUnit.inch: 'in',
                        LengthUnit.ftIn: 'ft · in',
                      },
                      value: preferences.lengthUnit,
                      onChanged: preferences.setLengthUnit,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaSwitchRow(
                      label: s.hideWeightTrackingLabel,
                      value: preferences.hideWeightTracking,
                      onChanged: preferences.setHideWeightTracking,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaStatus(
                s.unitsNonDestructiveNote,
                icon: Icons.lock_outline_rounded,
              ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

class _UnitSystemCard extends StatelessWidget {
  const _UnitSystemCard({
    required this.title,
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String summary;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: SnaparaSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: SnaparaShape.surface,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.readingText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(summary, style: context.secondaryText),
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected
                      ? context.accentInk
                      : context.palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
