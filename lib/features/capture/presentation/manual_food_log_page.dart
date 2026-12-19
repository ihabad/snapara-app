import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lifestyle/domain/lifestyle_entry.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';

/// Screen 30 — Manual Food Logging.
/// Clean, private manual entry with zero invented quantities or prefilled
/// calories/macros. Saves directly to encrypted local SQLCipher `nutrition_entries`.
class ManualFoodLogPage extends StatefulWidget {
  const ManualFoodLogPage({
    required this.lifestyle,
    required this.journeyId,
    required this.onMealSaved,
    super.key,
  });

  final LifestyleController lifestyle;
  final String journeyId;
  final VoidCallback onMealSaved;

  @override
  State<ManualFoodLogPage> createState() => _ManualFoodLogPageState();
}

class _ManualFoodLogPageState extends State<ManualFoodLogPage> {
  final _form = GlobalKey<FormState>();
  MealSlot _slot = MealSlot.lunch;
  final _foodName = TextEditingController();
  final _serving = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _foodName.dispose();
    _serving.dispose();
    _calories.dispose();
    _protein.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final name = _foodName.text.trim();
    final serving = _serving.text.trim();
    final note = serving.isEmpty ? name : '$name · $serving';
    final rawCal = _calories.text.trim();
    final calories = rawCal.isEmpty ? null : int.tryParse(rawCal);
    final rawProtein = _protein.text.trim();
    final proteinGrams = rawProtein.isEmpty
        ? null
        : double.tryParse(rawProtein.replaceAll(',', '.'));
    final proteinTenthsG = proteinGrams == null
        ? null
        : (proteinGrams * 10).round();

    final ok = await widget.lifestyle.saveNutrition(
      journeyId: widget.journeyId,
      loggedAt: DateTime.now(),
      mealSlot: _slot,
      calories: calories,
      proteinTenthsG: proteinTenthsG,
      note: note,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      widget.onMealSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).foodLogSavedNotice),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(SnaparaTab.smartCamera.path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return SnaparaScaffold(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
            child: SnaparaTopBar(
              leading: SnaparaIconButton(
                label: s.showcaseBack,
                icon: Icons.arrow_back_ios_new_rounded,
                onPressed: _saving
                    ? null
                    : () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaTab.smartCamera.path);
                        }
                      },
              ),
              title: s.foodLogManualTitle,
              centerTitle: true,
              trailing: const SizedBox(width: SnaparaSpace.minTarget),
            ),
          ),
          const SnaparaDivider(),
        ],
      ),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaHeading(s.mealSlotLabel),
            const SizedBox(height: SnaparaSpace.sm),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                for (final slot in MealSlot.values)
                  SnaparaAction(
                    label: DomainLabels.mealSlot(s, slot),
                    kind: _slot == slot
                        ? SnaparaActionStyle.primary
                        : SnaparaActionStyle.secondary,
                    onPressed: () => setState(() => _slot = slot),
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.lg),
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
                boxShadow: context.subtleCardShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.all(SnaparaSpace.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SnaparaField(
                      label: s.foodLogFoodNameLabel,
                      externalLabel: true,
                      hintText: s.foodLogFoodNameHint,
                      fillColor: palette.surfaceContainerLowest,
                      controller: _foodName,
                      textCapitalization: TextCapitalization.sentences,
                      action: TextInputAction.next,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? s.foodLogFoodNameRequired
                          : null,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaField(
                      label: s.foodLogServingLabel,
                      externalLabel: true,
                      hintText: s.foodLogServingHint,
                      fillColor: palette.surfaceContainerLowest,
                      controller: _serving,
                      action: TextInputAction.next,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaField(
                      label: s.caloriesOptionalLabel,
                      externalLabel: true,
                      fillColor: palette.surfaceContainerLowest,
                      controller: _calories,
                      keyboardType: TextInputType.number,
                      action: TextInputAction.next,
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return null;
                        final parsed = int.tryParse(trimmed);
                        if (parsed == null || parsed < 0 || parsed > 20000) {
                          return s.fieldRequiredError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaField(
                      label: s.foodLogProteinLabel,
                      externalLabel: true,
                      fillColor: palette.surfaceContainerLowest,
                      controller: _protein,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      action: TextInputAction.done,
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return null;
                        final parsed = double.tryParse(
                          trimmed.replaceAll(',', '.'),
                        );
                        if (parsed == null || parsed < 0 || parsed > 1000) {
                          return s.fieldRequiredError;
                        }
                        return null;
                      },
                    ),
                    if (_saving) ...[
                      const SizedBox(height: SnaparaSpace.md),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: SnaparaSpace.xl),
                    SnaparaAction(
                      label: s.saveAction,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            Center(
              child: SnaparaStatus(
                s.captureEncryptedBadge,
                icon: Icons.lock_outline_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
