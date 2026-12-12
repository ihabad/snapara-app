import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_preferences.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/progress_records.dart';
import '../domain/unit_converter.dart';
import '../presentation/progress_controller.dart';

Future<bool> showWeightEditorSheet(
  BuildContext context, {
  required ProgressController controller,
  required String journeyId,
  required WeightUnit unit,
  required DateTime defaultDate,
  WeightRecord? editing,
}) async =>
    (await showSnaparaSheet<bool>(
      context,
      title: AppLocalizations.of(context).weightAddAction,
      closeLabel: AppLocalizations.of(context).showcaseClose,
      builder: (_) => _WeightEditorForm(
        controller: controller,
        journeyId: journeyId,
        unit: unit,
        defaultDate: defaultDate,
        editing: editing,
      ),
    )) ??
    false;

Future<bool> showMeasurementEditorSheet(
  BuildContext context, {
  required ProgressController controller,
  required String journeyId,
  required LengthUnit unit,
  required DateTime defaultDate,
  String? initialMetricKey,
  MeasurementRecord? editing,
}) async {
  final s = AppLocalizations.of(context);
  final effectiveKey = editing?.metricKey ?? initialMetricKey;
  final title = effectiveKey == MeasurementMetric.height.storageKey
      ? s.heightLogAction
      : s.measurementAddAction;
  return (await showSnaparaSheet<bool>(
        context,
        title: title,
        closeLabel: s.showcaseClose,
        builder: (_) => _MeasurementEditorForm(
          controller: controller,
          journeyId: journeyId,
          unit: unit,
          defaultDate: defaultDate,
          initialMetricKey: initialMetricKey,
          editing: editing,
        ),
      )) ??
      false;
}

class _WeightEditorForm extends StatefulWidget {
  const _WeightEditorForm({
    required this.controller,
    required this.journeyId,
    required this.unit,
    required this.defaultDate,
    this.editing,
  });

  final ProgressController controller;
  final String journeyId;
  final WeightUnit unit;
  final DateTime defaultDate;
  final WeightRecord? editing;

  @override
  State<_WeightEditorForm> createState() => _WeightEditorFormState();
}

class _WeightEditorFormState extends State<_WeightEditorForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _value = TextEditingController(
    text: UnitConverter.weightInputInitialValue(
      widget.editing?.weightGrams ??
          widget.controller.allWeights.lastOrNull?.weightGrams ??
          70000,
      widget.unit,
    ),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.editing?.note ?? '',
  );
  late DateTime _recordedAt = widget.editing?.recordedAt ?? _stamp(widget.defaultDate);
  bool _saving = false;

  static DateTime _stamp(DateTime d) {
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return now;
    }
    return DateTime(d.year, d.month, d.day, 9, 0);
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    final current =
        double.tryParse(_value.text.trim().replaceAll(',', '.')) ?? 70.0;
    final next = (current + delta).clamp(0.0, 999.0);
    _value.text = next.toStringAsFixed(1);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordedAt,
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _recordedAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _recordedAt.hour,
          _recordedAt.minute,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    final grams = UnitConverter.parseWeightInputToGrams(
      _value.text,
      widget.unit,
    );
    if (grams == null) return;

    final s = AppLocalizations.of(context);
    if (UnitConverter.exceedsGentleDailyDelta(
      widget.controller.allWeights,
      _recordedAt,
      grams,
      editingId: widget.editing?.id,
    )) {
      final confirmed = await confirmSnaparaAction(
        context,
        title: s.weightLargeDeltaTitle,
        confirm: s.saveAction,
        cancel: s.cancelAction,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _saving = true);
    final ok = await widget.controller.saveWeight(
      id: widget.editing?.id,
      journeyId: widget.journeyId,
      recordedAt: _recordedAt,
      weightGrams: grams,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final unitSuffix = DomainLabels.weightUnitName(widget.unit);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaField(
            label: '${s.weightSectionTitle} ($unitSuffix)',
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              if (UnitConverter.parseWeightInputToGrams(
                    value ?? '',
                    widget.unit,
                  ) ==
                  null) {
                return s.weightRangeInvalidError;
              }
              return null;
            },
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (final step in [-1.0, -0.1, 0.1, 1.0])
                SnaparaAction(
                  label: step > 0 ? '+$step' : '$step',
                  kind: SnaparaActionStyle.secondary,
                  onPressed: () => _nudge(step),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label:
                '${_recordedAt.year}-${_recordedAt.month.toString().padLeft(2, '0')}-${_recordedAt.day.toString().padLeft(2, '0')}',
            icon: Icons.calendar_today_rounded,
            kind: SnaparaActionStyle.secondary,
            onPressed: _pickDate,
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaField(label: s.noteOptionalLabel, controller: _note),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaStatus(
            s.weightMedicalDisclaimer,
            icon: Icons.info_outline_rounded,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _submit,
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.deleteAction,
              kind: SnaparaActionStyle.secondary,
              onPressed: _saving
                  ? null
                  : () async {
                      final ok = await widget.controller.deleteWeight(
                        widget.editing!.id,
                      );
                      if (ok && context.mounted) Navigator.pop(context, true);
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class _MeasurementEditorForm extends StatefulWidget {
  const _MeasurementEditorForm({
    required this.controller,
    required this.journeyId,
    required this.unit,
    required this.defaultDate,
    this.initialMetricKey,
    this.editing,
  });

  final ProgressController controller;
  final String journeyId;
  final LengthUnit unit;
  final DateTime defaultDate;
  final String? initialMetricKey;
  final MeasurementRecord? editing;

  @override
  State<_MeasurementEditorForm> createState() => _MeasurementEditorFormState();
}

class _MeasurementEditorFormState extends State<_MeasurementEditorForm> {
  final _form = GlobalKey<FormState>();
  late String _metricKey =
      widget.editing?.metricKey ??
      widget.initialMetricKey ??
      MeasurementMetric.waist.storageKey;
  late final TextEditingController _value = TextEditingController(
    text: widget.editing == null
        ? ''
        : UnitConverter.lengthInputInitialValue(
            widget.editing!.valueMillimeters,
            widget.unit,
          ),
  );
  late final TextEditingController _feetCtrl = TextEditingController(
    text: widget.editing == null
        ? ''
        : UnitConverter.splitMmToFeetInches(
            widget.editing!.valueMillimeters,
          ).feet.toString(),
  );
  late final TextEditingController _inchesCtrl = TextEditingController(
    text: widget.editing == null
        ? ''
        : UnitConverter.splitMmToFeetInches(
            widget.editing!.valueMillimeters,
          ).inches.toStringAsFixed(1),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.editing?.note ?? '',
  );
  bool _saving = false;

  bool get _isHeight => _metricKey == MeasurementMetric.height.storageKey;

  int? _resolveMm() {
    if (widget.unit == LengthUnit.ftIn) {
      final feet = int.tryParse(_feetCtrl.text.trim());
      final inches = double.tryParse(
        _inchesCtrl.text.trim().replaceAll(',', '.'),
      );
      if (feet == null || inches == null) return null;
      return UnitConverter.parseFeetInchesToMm(
        feet,
        inches,
        heightRange: _isHeight,
      );
    }
    return UnitConverter.parseLengthInputToMm(
      _value.text,
      widget.unit,
      heightRange: _isHeight,
    );
  }

  @override
  void dispose() {
    _value.dispose();
    _feetCtrl.dispose();
    _inchesCtrl.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    final mm = _resolveMm();
    if (mm == null) return;
    setState(() => _saving = true);
    final ok = await widget.controller.saveMeasurement(
      id: widget.editing?.id,
      journeyId: widget.journeyId,
      recordedAt: widget.editing?.recordedAt ?? DateTime.now(),
      metricKey: _metricKey,
      valueMillimeters: mm,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final unitSuffix = DomainLabels.lengthUnitName(widget.unit);
    final metrics = _metricKey == MeasurementMetric.height.storageKey
        ? const [MeasurementMetric.height]
        : [
            for (final m in MeasurementMetric.values)
              if (m != MeasurementMetric.height) m,
          ];
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (metrics.length > 1) ...[
            SnaparaHeading(s.measurementMetricLabel),
            const SizedBox(height: SnaparaSpace.sm),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                for (final metric in metrics)
                  SnaparaAction(
                    label: DomainLabels.measurementMetric(s, metric.storageKey),
                    kind: _metricKey == metric.storageKey
                        ? SnaparaActionStyle.primary
                        : SnaparaActionStyle.secondary,
                    onPressed: () =>
                        setState(() => _metricKey = metric.storageKey),
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.lg),
          ],
          if (widget.unit == LengthUnit.ftIn)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SnaparaField(
                    label: s.unitsFeetLabel,
                    controller: _feetCtrl,
                    keyboardType: TextInputType.number,
                    validator: (_) {
                      if (_resolveMm() == null) {
                        return _isHeight
                            ? s.heightOptionalValidationError
                            : s.measurementRangeInvalidError;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: SnaparaSpace.md),
                Expanded(
                  child: SnaparaField(
                    label: s.unitsInchesLabel,
                    controller: _inchesCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (_) {
                      if (_resolveMm() == null) {
                        return _isHeight
                            ? s.heightOptionalValidationError
                            : s.measurementRangeInvalidError;
                      }
                      return null;
                    },
                  ),
                ),
              ],
            )
          else
            SnaparaField(
              label: _isHeight
                  ? s.journeyHeightOptional(unitSuffix)
                  : s.measurementValueLabel(unitSuffix),
              controller: _value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                if (UnitConverter.parseLengthInputToMm(
                      value ?? '',
                      widget.unit,
                      heightRange: _isHeight,
                    ) ==
                    null) {
                  return _isHeight
                      ? s.heightOptionalValidationError
                      : s.measurementRangeInvalidError;
                }
                return null;
              },
            ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaField(label: s.noteOptionalLabel, controller: _note),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _submit,
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.deleteAction,
              kind: SnaparaActionStyle.secondary,
              onPressed: _saving
                  ? null
                  : () async {
                      final ok = await widget.controller.deleteMeasurement(
                        widget.editing!.id,
                      );
                      if (ok && context.mounted) Navigator.pop(context, true);
                    },
            ),
          ],
        ],
      ),
    );
  }
}
