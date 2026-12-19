import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lifestyle/domain/lifestyle_entry.dart';
import '../../lifestyle/presentation/lifestyle_controller.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/capture_media.dart';
import '../domain/food_scanner.dart';

/// Screens 28–29 — Food Scanner & AI Estimate Review.
/// Checks explicit external AI consent, never fabricates quantities or macros
/// when AI analysis is unavailable, labels every AI candidate explicitly as
/// "AI Estimate", and provides direct fallback to Screen 30 Manual Food Logging.
class FoodScannerPage extends StatefulWidget {
  const FoodScannerPage({
    required this.preferences,
    required this.lifestyle,
    required this.journeyId,
    required this.onMealSaved,
    this.estimator = const UnavailableFoodScanEstimator(),
    this.driver,
    super.key,
  });

  final PreferencesController preferences;
  final LifestyleController lifestyle;
  final String journeyId;
  final VoidCallback onMealSaved;
  final FoodScanEstimator estimator;
  final DeviceCaptureDriver? driver;

  @override
  State<FoodScannerPage> createState() => _FoodScannerPageState();
}

class _FoodScannerPageState extends State<FoodScannerPage> {
  bool _scanning = false;
  bool _saving = false;
  FoodScanResult? _result;
  MealSlot _slot = MealSlot.lunch;
  final _nameController = TextEditingController();
  final _servingController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  Future<void> _scanMeal() async {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _result = null;
    });
    Uint8List bytes = Uint8List(0);
    if (widget.driver != null) {
      try {
        final access = await widget.driver!.initialize(
          CameraFacing.rear,
          requestAccess: true,
        );
        if (access == CameraAccess.ready) {
          final captured = await widget.driver!.capture(CameraFacing.rear);
          if (captured is NativePhoto) {
            bytes = captured.preview;
          }
        }
      } catch (_) {
        // Proceed cleanly to estimator / unavailable fallback.
      }
    }

    final result = await widget.estimator.analyzeMealPhoto(bytes);
    if (!mounted) return;
    if (result.kind == FoodScanOutcomeKind.estimated &&
        result.items.isNotEmpty) {
      final first = result.items.first;
      _nameController.text = first.name;
      _servingController.text = first.servingNote ?? '';
      _caloriesController.text = first.estimatedCalories?.toString() ?? '';
      _proteinController.text = first.estimatedProteinGrams == null
          ? ''
          : first.estimatedProteinGrams!.toStringAsFixed(0);
    }
    setState(() {
      _scanning = false;
      _result = result;
    });
  }

  Future<void> _saveEstimate() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);

    final serving = _servingController.text.trim();
    final note = serving.isEmpty ? name : '$name · $serving';
    final rawCal = _caloriesController.text.trim();
    final calories = rawCal.isEmpty ? null : int.tryParse(rawCal);
    final rawProtein = _proteinController.text.trim();
    final proteinGrams = rawProtein.isEmpty
        ? null
        : double.tryParse(rawProtein.replaceAll(',', '.'));
    final proteinTenths = proteinGrams == null
        ? null
        : (proteinGrams * 10).round();

    final ok = await widget.lifestyle.saveNutrition(
      journeyId: widget.journeyId,
      loggedAt: DateTime.now(),
      mealSlot: _slot,
      calories: calories,
      proteinTenthsG: proteinTenths,
      note: note,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      widget.onMealSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).foodLogSavedNotice)),
      );
      if (context.canPop()) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.preferences,
      builder: (context, _) {
        final hasAiConsent = widget.preferences.externalAiConsentGranted;
        final result = _result;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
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
                  title: s.foodScannerTitle,
                  centerTitle: true,
                  trailing: const SizedBox(width: SnaparaSpace.minTarget),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              Text(s.foodScannerSubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.lg),
              if (!hasAiConsent) ...[
                _InfoCard(
                  icon: Icons.shield_outlined,
                  title: s.foodScannerConsentRequiredTitle,
                  body: s.foodScannerConsentRequiredBody,
                  children: [
                    SnaparaAction(
                      label: s.foodScannerManualAction,
                      icon: Icons.edit_note_rounded,
                      onPressed: () => context.push('/capture/food-log'),
                    ),
                    const SizedBox(height: SnaparaSpace.sm + 2),
                    SnaparaAction(
                      label: s.foodScannerEnableConsentAction,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: () =>
                          context.push('/onboarding/camera-consent?return=1'),
                    ),
                  ],
                ),
              ] else if (result != null &&
                  result.kind == FoodScanOutcomeKind.estimated &&
                  result.items.isNotEmpty) ...[
                // Screen 29 — AI Estimate Review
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
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppTheme.brandAccent,
                                borderRadius: SnaparaShape.pill,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: Text(
                                  s.foodScannerAiEstimateBadge,
                                  style: context.metadata.copyWith(
                                    color: AppTheme.pureBlack,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaSpace.sm),
                        Text(
                          s.foodScannerAiDisclaimer,
                          style: context.secondaryText,
                        ),
                        const SizedBox(height: SnaparaSpace.lg),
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
                        SnaparaField(
                          label: s.foodLogFoodNameLabel,
                          externalLabel: true,
                          controller: _nameController,
                          fillColor: palette.surfaceContainerLowest,
                        ),
                        const SizedBox(height: SnaparaSpace.md),
                        SnaparaField(
                          label: s.foodLogServingLabel,
                          externalLabel: true,
                          hintText: s.foodLogServingHint,
                          controller: _servingController,
                          fillColor: palette.surfaceContainerLowest,
                        ),
                        const SizedBox(height: SnaparaSpace.md),
                        SnaparaField(
                          label: s.caloriesOptionalLabel,
                          externalLabel: true,
                          controller: _caloriesController,
                          keyboardType: TextInputType.number,
                          fillColor: palette.surfaceContainerLowest,
                        ),
                        const SizedBox(height: SnaparaSpace.md),
                        SnaparaField(
                          label: s.foodLogProteinLabel,
                          externalLabel: true,
                          controller: _proteinController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          fillColor: palette.surfaceContainerLowest,
                        ),
                        const SizedBox(height: SnaparaSpace.xl),
                        SnaparaAction(
                          label: s.saveAction,
                          onPressed: _saving ? null : _saveEstimate,
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                if (_scanning) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                if (result != null &&
                    (result.kind == FoodScanOutcomeKind.unavailable ||
                        result.kind == FoodScanOutcomeKind.failed)) ...[
                  _InfoCard(
                    icon: Icons.info_outline_rounded,
                    title: s.foodScannerUnavailableTitle,
                    body: s.foodScannerUnavailableBody,
                    children: [
                      SnaparaAction(
                        label: s.foodScannerManualAction,
                        icon: Icons.edit_note_rounded,
                        onPressed: () => context.push('/capture/food-log'),
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                _InfoCard(
                  icon: Icons.restaurant_outlined,
                  title: s.cameraModeFoodScanner,
                  body: s.foodScannerSubtitle,
                  children: [
                    SnaparaAction(
                      label: s.foodScannerCaptureAction,
                      icon: Icons.camera_alt_outlined,
                      onPressed: _scanning ? null : _scanMeal,
                    ),
                    const SizedBox(height: SnaparaSpace.sm + 2),
                    SnaparaAction(
                      label: s.foodScannerManualAction,
                      icon: Icons.edit_note_rounded,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: _scanning
                          ? null
                          : () => context.push('/capture/food-log'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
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
            Row(
              children: [
                Icon(icon, size: 22, color: context.accentInk),
                const SizedBox(width: SnaparaSpace.md),
                Expanded(child: Text(title, style: context.cardTitle)),
              ],
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Text(body, style: context.secondaryText),
            const SizedBox(height: SnaparaSpace.lg),
            ...children,
          ],
        ),
      ),
    );
  }
}
