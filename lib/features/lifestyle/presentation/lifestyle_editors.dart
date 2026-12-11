import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/lifestyle_entry.dart';
import '../presentation/lifestyle_controller.dart';

Future<bool> showNutritionEditorSheet(
  BuildContext context, {
  required LifestyleController controller,
  required String journeyId,
  required DateTime day,
  NutritionEntry? editing,
}) async =>
    (await showSnaparaSheet<bool>(
      context,
      title: AppLocalizations.of(context).showcaseNutrition,
      closeLabel: AppLocalizations.of(context).showcaseClose,
      builder: (_) => _NutritionEditorForm(
        controller: controller,
        journeyId: journeyId,
        day: day,
        editing: editing,
      ),
    )) ??
    false;

Future<bool> showSleepEditorSheet(
  BuildContext context, {
  required LifestyleController controller,
  required String journeyId,
  required DateTime day,
  SleepEntry? editing,
}) async =>
    (await showSnaparaSheet<bool>(
      context,
      title: AppLocalizations.of(context).showcaseSleep,
      closeLabel: AppLocalizations.of(context).showcaseClose,
      builder: (_) => _SleepEditorForm(
        controller: controller,
        journeyId: journeyId,
        day: day,
        editing: editing,
      ),
    )) ??
    false;

Future<bool> showActivityEditorSheet(
  BuildContext context, {
  required LifestyleController controller,
  required String journeyId,
  required DateTime day,
  ActivityEntry? editing,
}) async =>
    (await showSnaparaSheet<bool>(
      context,
      title: AppLocalizations.of(context).showcaseActivity,
      closeLabel: AppLocalizations.of(context).showcaseClose,
      builder: (_) => _ActivityEditorForm(
        controller: controller,
        journeyId: journeyId,
        day: day,
        editing: editing,
      ),
    )) ??
    false;

Future<bool> showHabitCreatorSheet(
  BuildContext context, {
  required LifestyleController controller,
  required String journeyId,
}) async =>
    (await showSnaparaSheet<bool>(
      context,
      title: AppLocalizations.of(context).habitAddAction,
      closeLabel: AppLocalizations.of(context).showcaseClose,
      builder: (_) => _HabitCreatorForm(
        controller: controller,
        journeyId: journeyId,
      ),
    )) ??
    false;

DateTime _stampForDay(DateTime day) {
  final now = DateTime.now();
  if (day.year == now.year && day.month == now.month && day.day == now.day) {
    return now;
  }
  return DateTime(day.year, day.month, day.day, 12, 0);
}

class _NutritionEditorForm extends StatefulWidget {
  const _NutritionEditorForm({
    required this.controller,
    required this.journeyId,
    required this.day,
    this.editing,
  });

  final LifestyleController controller;
  final String journeyId;
  final DateTime day;
  final NutritionEntry? editing;

  @override
  State<_NutritionEditorForm> createState() => _NutritionEditorFormState();
}

class _NutritionEditorFormState extends State<_NutritionEditorForm> {
  final _form = GlobalKey<FormState>();
  late MealSlot _slot = widget.editing?.mealSlot ?? MealSlot.breakfast;
  late final TextEditingController _calories = TextEditingController(
    text: widget.editing?.calories?.toString() ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.editing?.note ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _calories.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final rawCal = _calories.text.trim();
    final calories = rawCal.isEmpty ? null : int.tryParse(rawCal);
    final ok = await widget.controller.saveNutrition(
      id: widget.editing?.id,
      journeyId: widget.journeyId,
      loggedAt: widget.editing?.loggedAt ?? _stampForDay(widget.day),
      mealSlot: _slot,
      calories: calories,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          SnaparaField(
            label: s.noteOptionalLabel,
            controller: _note,
            action: TextInputAction.next,
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaField(
            label: s.caloriesOptionalLabel,
            controller: _calories,
            keyboardType: TextInputType.number,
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
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _save,
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.deleteAction,
              kind: SnaparaActionStyle.secondary,
              onPressed: _saving
                  ? null
                  : () async {
                      final ok = await widget.controller.deleteNutrition(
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

class _SleepEditorForm extends StatefulWidget {
  const _SleepEditorForm({
    required this.controller,
    required this.journeyId,
    required this.day,
    this.editing,
  });

  final LifestyleController controller;
  final String journeyId;
  final DateTime day;
  final SleepEntry? editing;

  @override
  State<_SleepEditorForm> createState() => _SleepEditorFormState();
}

class _SleepEditorFormState extends State<_SleepEditorForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _minutes = TextEditingController(
    text: (widget.editing?.durationMinutes ?? 450).toString(),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.editing?.note ?? '',
  );
  late int _quality = widget.editing?.quality ?? 4;
  bool _saving = false;

  @override
  void dispose() {
    _minutes.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final minutes = int.parse(_minutes.text.trim());
    final ok = await widget.controller.saveSleep(
      id: widget.editing?.id,
      journeyId: widget.journeyId,
      sleepDate: widget.editing?.sleepDate ?? _stampForDay(widget.day),
      durationMinutes: minutes,
      quality: _quality,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaField(
            label: s.sleepDurationLabel,
            controller: _minutes,
            keyboardType: TextInputType.number,
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              if (parsed == null || parsed < 1 || parsed > 1440) {
                return s.fieldRequiredError;
              }
              return null;
            },
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(s.sleepQualityLabel),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (var q = 1; q <= 5; q++)
                SnaparaAction(
                  label: '$q',
                  kind: _quality == q
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _quality = q),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaField(label: s.noteOptionalLabel, controller: _note),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _save,
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.deleteAction,
              kind: SnaparaActionStyle.secondary,
              onPressed: _saving
                  ? null
                  : () async {
                      final ok = await widget.controller.deleteSleep(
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

class _ActivityEditorForm extends StatefulWidget {
  const _ActivityEditorForm({
    required this.controller,
    required this.journeyId,
    required this.day,
    this.editing,
  });

  final LifestyleController controller;
  final String journeyId;
  final DateTime day;
  final ActivityEntry? editing;

  @override
  State<_ActivityEditorForm> createState() => _ActivityEditorFormState();
}

class _ActivityEditorFormState extends State<_ActivityEditorForm> {
  final _form = GlobalKey<FormState>();
  late ActivityKind _kind = widget.editing?.activityType ?? ActivityKind.walk;
  late final TextEditingController _minutes = TextEditingController(
    text: (widget.editing?.durationMinutes ?? 30).toString(),
  );
  late final TextEditingController _calories = TextEditingController(
    text: widget.editing?.calories?.toString() ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.editing?.note ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _minutes.dispose();
    _calories.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final rawCal = _calories.text.trim();
    final calories = rawCal.isEmpty ? null : int.tryParse(rawCal);
    final ok = await widget.controller.saveActivity(
      id: widget.editing?.id,
      journeyId: widget.journeyId,
      loggedAt: widget.editing?.loggedAt ?? _stampForDay(widget.day),
      activityType: _kind,
      durationMinutes: int.parse(_minutes.text.trim()),
      calories: calories,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaHeading(s.activityTypeLabel),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (final kind in ActivityKind.values)
                SnaparaAction(
                  label: DomainLabels.activityType(s, kind),
                  kind: _kind == kind
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _kind = kind),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaField(
            label: s.activityDurationLabel,
            controller: _minutes,
            keyboardType: TextInputType.number,
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              if (parsed == null || parsed < 1 || parsed > 1440) {
                return s.fieldRequiredError;
              }
              return null;
            },
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaField(
            label: s.caloriesOptionalLabel,
            controller: _calories,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaField(label: s.noteOptionalLabel, controller: _note),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _save,
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaAction(
              label: s.deleteAction,
              kind: SnaparaActionStyle.secondary,
              onPressed: _saving
                  ? null
                  : () async {
                      final ok = await widget.controller.deleteActivity(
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

class _HabitCreatorForm extends StatefulWidget {
  const _HabitCreatorForm({required this.controller, required this.journeyId});

  final LifestyleController controller;
  final String journeyId;

  @override
  State<_HabitCreatorForm> createState() => _HabitCreatorFormState();
}

class _HabitCreatorFormState extends State<_HabitCreatorForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  int _target = 1;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final ok = await widget.controller.createHabit(
      journeyId: widget.journeyId,
      title: _title.text.trim(),
      targetPerDay: _target,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaField(
            label: s.habitTitleLabel,
            controller: _title,
            validator: (value) => (value == null || value.trim().isEmpty)
                ? s.fieldRequiredError
                : null,
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(s.habitTargetLabel),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (final count in [1, 2, 3, 5, 8])
                SnaparaAction(
                  label: '$count',
                  kind: _target == count
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _target = count),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
