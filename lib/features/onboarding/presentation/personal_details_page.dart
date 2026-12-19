import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../progress/domain/progress_records.dart';
import '../../progress/domain/unit_converter.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../reports/presentation/reports_controller.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';

/// Screen 11 — Personal Details / Body Profile.
/// Optional Age (not birth year), optional Height, and optional Weight —
/// strictly empty initially. Persists body/health values strictly inside the
/// encrypted on-device SQLCipher vault and offers Continue + Skip for Now.
class PersonalDetailsPage extends StatefulWidget {
  const PersonalDetailsPage({
    required this.preferences,
    this.journeys,
    this.progress,
    this.reports,
    this.onSyncDomainData,
    super.key,
  });

  final PreferencesController preferences;
  final JourneyController? journeys;
  final ProgressController? progress;
  final ReportsController? reports;
  final VoidCallback? onSyncDomainData;

  @override
  State<PersonalDetailsPage> createState() => _PersonalDetailsPageState();
}

class _PersonalDetailsPageState extends State<PersonalDetailsPage> {
  final _form = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  String _heightUnitLabel() => switch (widget.preferences.lengthUnit) {
    LengthUnit.cm => 'cm',
    LengthUnit.inch || LengthUnit.ftIn => 'in',
  };

  String _weightUnitLabel() => switch (widget.preferences.weightUnit) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb || WeightUnit.stLb || WeightUnit.lbOz => 'lb',
  };

  int? _parseHeightMm(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return null;
    final mm = widget.preferences.lengthUnit == LengthUnit.cm
        ? (parsed * 10).round()
        : (parsed * 25.4).round();
    return mm;
  }

  int? _parseWeightGrams(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return null;
    return widget.preferences.weightUnit == WeightUnit.kg
        ? UnitConverter.kgToGrams(parsed)
        : UnitConverter.lbToGrams(parsed);
  }

  Future<void> _continue() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final ageText = _age.text.trim();
    final ageYears = ageText.isEmpty ? null : int.tryParse(ageText);
    final heightMm = _parseHeightMm(_height.text);
    final weightGrams = widget.preferences.hideWeightTracking
        ? null
        : _parseWeightGrams(_weight.text);

    if (ageYears != null || heightMm != null) {
      await widget.reports?.saveBodyProfile(
        ageYears: ageYears,
        heightMillimeters: heightMm,
        includeWeight: !widget.preferences.hideWeightTracking,
      );
    }

    final activeJourney = widget.journeys?.activeJourney;
    if (activeJourney != null && widget.progress != null) {
      final now = DateTime.now();
      if (heightMm != null) {
        await widget.progress!.saveMeasurement(
          journeyId: activeJourney.id,
          recordedAt: now,
          metricKey: MeasurementMetric.height.storageKey,
          valueMillimeters: heightMm,
        );
      }
      if (weightGrams != null) {
        await widget.progress!.saveWeight(
          journeyId: activeJourney.id,
          recordedAt: now,
          weightGrams: weightGrams,
        );
      }
    }

    unawaited(widget.preferences.setBodyProfileCompleted(true));
    widget.onSyncDomainData?.call();
    if (!mounted) return;
    setState(() => _saving = false);
    context.push('/onboarding/experience');
  }

  void _skip() {
    if (_saving) return;
    unawaited(widget.preferences.setBodyProfileCompleted(true));
    context.push('/onboarding/experience');
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaTab.home.path);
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
                onPressed: _saving ? null : _back,
              ),
              title: s.onboardingProfileTitle,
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
            const SizedBox(height: SnaparaSpace.md),
            const Center(child: SnaparaBrandMark(size: 48, framedOnDark: true)),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaHeading(
              s.onboardingProfileTitle,
              page: true,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Text(
              s.onboardingProfileSubtitle,
              textAlign: TextAlign.center,
              style: context.secondaryText,
            ),
            const SizedBox(height: SnaparaSpace.xl),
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
                    TextFormField(
                      controller: _age,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      style: context.readingText,
                      decoration: InputDecoration(
                        labelText: s.onboardingAgeLabel,
                        hintText: s.onboardingAgeHint,
                        filled: true,
                        fillColor: palette.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: SnaparaShape.control,
                          borderSide: BorderSide(color: context.hairlineColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: SnaparaShape.control,
                          borderSide: BorderSide(color: context.hairlineColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: SnaparaShape.control,
                          borderSide: BorderSide(color: context.accentInk),
                        ),
                      ),
                      validator: (input) {
                        final trimmed = (input ?? '').trim();
                        if (trimmed.isEmpty) return null;
                        final value = int.tryParse(trimmed);
                        if (value == null || value < 13 || value > 120) {
                          return s.onboardingAgeValidation;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaField(
                      label: s.onboardingHeightOptional(_heightUnitLabel()),
                      externalLabel: true,
                      hintText: _heightUnitLabel(),
                      fillColor: palette.surfaceContainerLowest,
                      controller: _height,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      action: widget.preferences.hideWeightTracking
                          ? TextInputAction.done
                          : TextInputAction.next,
                      validator: (input) {
                        final trimmed = (input ?? '').trim();
                        if (trimmed.isEmpty) return null;
                        final mm = _parseHeightMm(trimmed);
                        if (mm == null || mm < 1000 || mm > 2500) {
                          return s.heightOptionalValidationError;
                        }
                        return null;
                      },
                    ),
                    if (!widget.preferences.hideWeightTracking) ...[
                      const SizedBox(height: SnaparaSpace.md),
                      SnaparaField(
                        label: s.onboardingWeightOptional(_weightUnitLabel()),
                        externalLabel: true,
                        hintText: _weightUnitLabel(),
                        fillColor: palette.surfaceContainerLowest,
                        controller: _weight,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        action: TextInputAction.done,
                        validator: (input) {
                          final trimmed = (input ?? '').trim();
                          if (trimmed.isEmpty) return null;
                          final grams = _parseWeightGrams(trimmed);
                          if (grams == null ||
                              grams < 20000 ||
                              grams > 400000) {
                            return s.weightOptionalValidationError;
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_saving) ...[
                      const SizedBox(height: SnaparaSpace.md),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: SnaparaSpace.xl),
                    SnaparaAction(
                      label: s.onboardingContinueAction,
                      onPressed: _saving ? null : _continue,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaAction(
                      label: s.onboardingSkipForNow,
                      kind: SnaparaActionStyle.plain,
                      onPressed: _saving ? null : _skip,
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
