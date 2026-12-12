import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../progress/domain/progress_records.dart';
import '../../progress/domain/unit_converter.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/journey.dart';
import '../presentation/journey_controller.dart';

Future<void> showJourneyManagerSheet(
  BuildContext context, {
  required JourneyController controller,
  required bool isPro,
}) => showSnaparaSheet<void>(
  context,
  title: AppLocalizations.of(context).journeysManageTitle,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final s = AppLocalizations.of(context);
      final active = controller.activeJourneys;
      final archived = controller.archivedJourneys;
      final selectedId = controller.activeJourney?.id;
      final freeLimitReached = !isPro && active.isNotEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.error == StorageFailure.limit || freeLimitReached) ...[
            SnaparaSurface(
              child: Text(s.journeyFreeLimitNotice, style: context.secondaryText),
            ),
            const SizedBox(height: SnaparaSpace.md),
          ],
          if (active.isNotEmpty) ...[
            SnaparaHeading(s.journeyActiveSection),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaGroup(
              rows: [
                for (final journey in active)
                  SnaparaRow(
                    icon: journey.id == selectedId
                        ? Icons.check_circle_rounded
                        : Icons.flag_outlined,
                    title: journey.title,
                    subtitle:
                        '${DomainLabels.goalType(s, journey.goalType)} · '
                        '${journey.durationDays == null ? s.journeyDurationOpenEnded : s.journeyDurationDays(journey.durationDays!)}',
                    onTap: () {
                      controller.selectJourney(journey.id);
                      Navigator.pop(sheetContext);
                    },
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                if (controller.activeJourney case final current?) ...[
                  SnaparaAction(
                    label: s.journeyEditAction,
                    icon: Icons.edit_outlined,
                    kind: SnaparaActionStyle.secondary,
                    onPressed: () {
                      controller.clearError();
                      showJourneyEditorSheet(
                        context,
                        controller: controller,
                        isPro: isPro,
                        editing: current,
                      );
                    },
                  ),
                  SnaparaAction(
                    label: s.journeyArchiveAction,
                    icon: Icons.archive_outlined,
                    kind: SnaparaActionStyle.secondary,
                    onPressed: () async {
                      final confirmed = await confirmSnaparaAction(
                        context,
                        title: s.journeyArchiveAction,
                        confirm: s.journeyArchiveAction,
                        cancel: s.cancelAction,
                      );
                      if (!confirmed) return;
                      await controller.setArchived(
                        id: current.id,
                        archived: true,
                        isPro: isPro,
                      );
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: SnaparaSpace.lg),
          ],
          SnaparaAction(
            label: s.journeyCreateAction,
            icon: Icons.add_rounded,
            onPressed: freeLimitReached
                ? null
                : () {
                    controller.clearError();
                    showJourneyEditorSheet(
                      context,
                      controller: controller,
                      isPro: isPro,
                    );
                  },
          ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: SnaparaSpace.xl),
            SnaparaHeading(s.journeyArchivedSection),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaGroup(
              rows: [
                for (final journey in archived)
                  SnaparaRow(
                    icon: Icons.inventory_2_outlined,
                    title: journey.title,
                    subtitle: s.journeyReactivateAction,
                    onTap: () async {
                      await controller.setArchived(
                        id: journey.id,
                        archived: false,
                        isPro: isPro,
                      );
                    },
                  ),
              ],
            ),
          ],
        ],
      );
    },
  ),
);

Future<void> showJourneyEditorSheet(
  BuildContext context, {
  required JourneyController controller,
  required bool isPro,
  Journey? editing,
  PreferencesController? preferences,
}) => showSnaparaSheet<void>(
  context,
  title: editing == null
      ? AppLocalizations.of(context).journeyCreateCardTitle
      : AppLocalizations.of(context).journeyEditAction,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) => JourneySetupForm(
    controller: controller,
    isPro: isPro,
    editing: editing,
    preferences: preferences,
    inModalSheet: true,
    onCompleted: () {
      if (sheetContext.mounted) Navigator.pop(sheetContext);
    },
  ),
);

class JourneySetupForm extends StatefulWidget {
  const JourneySetupForm({
    required this.controller,
    required this.isPro,
    this.editing,
    this.preferences,
    this.progress,
    this.inModalSheet = false,
    this.onCompleted,
    super.key,
  });

  final JourneyController controller;
  final bool isPro;
  final Journey? editing;
  final PreferencesController? preferences;
  final ProgressController? progress;
  final bool inModalSheet;
  final VoidCallback? onCompleted;

  @override
  State<JourneySetupForm> createState() => _JourneySetupFormState();
}

enum _DurationPreset { d30, d60, d90, custom, openEnded }

class _JourneySetupFormState extends State<JourneySetupForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.editing?.title ?? '',
  );
  late final TextEditingController _customDays = TextEditingController();
  late final TextEditingController _weightCtrl = TextEditingController();
  late final TextEditingController _heightCtrl = TextEditingController();
  late final TextEditingController _heightFeetCtrl = TextEditingController();
  late final TextEditingController _heightInchesCtrl = TextEditingController();
  late JourneyGoalType _goal =
      widget.editing?.goalType ?? JourneyGoalType.strength;
  late _DurationPreset _durationPreset;
  late DateTime _startDate = widget.editing?.startedAt ?? DateTime.now();
  late bool _dailyCheckIn = widget.preferences?.dailyCheckInEnabled ?? true;
  late TimeOfDay _checkInTime = TimeOfDay(
    hour: widget.preferences?.dailyCheckInHour ?? 8,
    minute: widget.preferences?.dailyCheckInMinute ?? 0,
  );
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final days = widget.editing?.durationDays;
    if (widget.editing == null || days == 90) {
      _durationPreset = _DurationPreset.d90;
    } else if (days == null) {
      _durationPreset = _DurationPreset.openEnded;
    } else if (days == 30) {
      _durationPreset = _DurationPreset.d30;
    } else if (days == 60) {
      _durationPreset = _DurationPreset.d60;
    } else {
      _durationPreset = _DurationPreset.custom;
      _customDays.text = days.toString();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _customDays.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _heightFeetCtrl.dispose();
    _heightInchesCtrl.dispose();
    super.dispose();
  }

  int? _parsedHeightMm() {
    final lengthUnit = widget.preferences?.lengthUnit ?? LengthUnit.cm;
    if (lengthUnit == LengthUnit.ftIn) {
      final fRaw = _heightFeetCtrl.text.trim();
      final iRaw = _heightInchesCtrl.text.trim().replaceAll(',', '.');
      if (fRaw.isEmpty && iRaw.isEmpty) return null;
      final feet = int.tryParse(fRaw);
      final inches = double.tryParse(iRaw.isEmpty ? '0' : iRaw);
      if (feet == null || inches == null) return -1;
      return UnitConverter.parseFeetInchesToMm(
            feet,
            inches,
            heightRange: true,
          ) ??
          -1;
    }
    final raw = _heightCtrl.text.trim();
    if (raw.isEmpty) return null;
    return UnitConverter.parseLengthInputToMm(
          raw,
          lengthUnit,
          heightRange: true,
        ) ??
        -1;
  }

  int? _parsedWeightGrams() {
    if (widget.preferences?.hideWeightTracking ?? false) return null;
    final raw = _weightCtrl.text.trim();
    if (raw.isEmpty) return null;
    final weightUnit = widget.preferences?.weightUnit ?? WeightUnit.kg;
    return UnitConverter.parseWeightInputToGrams(raw, weightUnit) ?? -1;
  }

  int? _resolvedDurationDays() => switch (_durationPreset) {
    _DurationPreset.d30 => 30,
    _DurationPreset.d60 => 60,
    _DurationPreset.d90 => 90,
    _DurationPreset.openEnded => null,
    _DurationPreset.custom => int.tryParse(_customDays.text.trim()),
  };

  List<JourneyGoalType> _availableGoals() {
    final goals = [...JourneyGoalType.primarySetupChoices];
    if (!goals.contains(_goal)) {
      goals.add(_goal);
    }
    return goals;
  }

  Future<void> _submit() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final editing = widget.editing;
    final durationDays = _resolvedDurationDays();
    final bool ok;
    String? createdJourneyId;
    if (editing == null) {
      final created = await widget.controller.createJourney(
        title: _title.text.trim(),
        goalType: _goal,
        startedAt: _startDate,
        durationDays: durationDays,
        isPro: widget.isPro,
      );
      ok = created != null;
      createdJourneyId = created?.id;
    } else {
      ok = await widget.controller.updateJourney(
        id: editing.id,
        title: _title.text.trim(),
        goalType: _goal,
        durationDays: durationDays,
      );
    }
    if (ok && widget.preferences != null) {
      await widget.preferences!.setDailyCheckInReminder(
        enabled: _dailyCheckIn,
        hour: _checkInTime.hour,
        minute: _checkInTime.minute,
      );
    }
    if (ok && createdJourneyId != null && widget.progress != null) {
      final weightGrams = _parsedWeightGrams();
      if (weightGrams != null && weightGrams > 0) {
        await widget.progress!.saveWeight(
          journeyId: createdJourneyId,
          recordedAt: _startDate,
          weightGrams: weightGrams,
        );
      }
      final heightMm = _parsedHeightMm();
      if (heightMm != null && heightMm > 0) {
        await widget.progress!.saveMeasurement(
          journeyId: createdJourneyId,
          recordedAt: _startDate,
          metricKey: MeasurementMetric.height.storageKey,
          valueMillimeters: heightMm,
        );
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final goalChoices = _availableGoals();
    final durationItems = <(_DurationPreset, String)>[
      (_DurationPreset.d30, s.journeyDurationShort(30)),
      (_DurationPreset.d60, s.journeyDurationShort(60)),
      (_DurationPreset.d90, s.journeyDurationShort(90)),
      (_DurationPreset.custom, s.journeyDurationCustom),
      (_DurationPreset.openEnded, s.journeyDurationOpenEnded),
    ];

    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final isTodayStart =
        _startDate.year == now.year &&
        _startDate.month == now.month &&
        _startDate.day == now.day;
    final startDateLabel = isTodayStart
        ? s.journeyStartDateToday
        : DateFormat.yMMMd(locale).format(_startDate);
    final formattedReminderTime = DateFormat.jm(locale).format(
      DateTime(
        now.year,
        now.month,
        now.day,
        _checkInTime.hour,
        _checkInTime.minute,
      ),
    );
    final parsedCustom = int.tryParse(_customDays.text.trim());
    final durationSummary = switch (_durationPreset) {
      _DurationPreset.d30 => s.journeyDurationDays(30),
      _DurationPreset.d60 => s.journeyDurationDays(60),
      _DurationPreset.d90 => s.journeyDurationDays(90),
      _DurationPreset.openEnded => s.journeyDurationOpenEnded,
      _DurationPreset.custom => parsedCustom != null
          ? s.journeyDurationDays(parsedCustom)
          : s.journeyDurationCustom,
    };

    final detailsFields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.inModalSheet) ...[
          SnaparaHeading(s.journeyCreateCardTitle),
          const SizedBox(height: SnaparaSpace.xs),
          Text(
            s.journeyDetailsTitle,
            style: context.secondaryText.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: SnaparaSpace.md),
        ],
        SnaparaField(
          label: s.journeyTitleFieldLabel,
          externalLabel: true,
          hintText: s.journeyTitlePlaceholder,
          fillColor: widget.inModalSheet
              ? context.palette.surfaceContainer
              : context.palette.surfaceContainerLowest,
          controller: _title,
          textCapitalization: TextCapitalization.words,
          action: _durationPreset == _DurationPreset.custom
              ? TextInputAction.next
              : TextInputAction.done,
          validator: (value) {
            final clean = (value ?? '').trim();
            if (clean.isEmpty || clean.length > 80) {
              return s.fieldRequiredError;
            }
            return null;
          },
          onSubmitted: _durationPreset == _DurationPreset.custom
              ? null
              : (_) => _submit(),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        Text(
          s.journeyGoalSectionLabel,
          style: context.secondaryText.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Wrap(
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.sm,
          children: [
            for (final goal in goalChoices)
              _JourneyOptionPill(
                label: DomainLabels.goalType(s, goal),
                selected: _goal == goal,
                onTap: () => setState(() => _goal = goal),
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        Text(
          s.journeyDurationLabel,
          style: context.secondaryText.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Wrap(
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.sm,
          children: [
            for (final (preset, label) in durationItems)
              _JourneyOptionPill(
                label: label,
                selected: _durationPreset == preset,
                onTap: () => setState(() => _durationPreset = preset),
              ),
          ],
        ),
        if (_durationPreset == _DurationPreset.custom) ...[
          const SizedBox(height: SnaparaSpace.md),
          TextFormField(
            controller: _customDays,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onFieldSubmitted: (_) => _submit(),
            style: context.readingText,
            decoration: InputDecoration(
              labelText: s.journeyCustomDaysLabel,
              hintText: s.journeyCustomDaysHint,
              filled: true,
              fillColor: widget.inModalSheet
                  ? context.palette.surfaceContainer
                  : context.palette.surfaceContainerLowest,
              constraints: const BoxConstraints(
                minHeight: SnaparaSpace.minTarget,
              ),
              border: OutlineInputBorder(
                borderRadius: SnaparaShape.control,
                borderSide: BorderSide(
                  color: context.palette.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              errorMaxLines: 2,
            ),
            validator: (value) {
              if (_durationPreset != _DurationPreset.custom) return null;
              final parsed = int.tryParse((value ?? '').trim());
              if (parsed == null || parsed < 1 || parsed > 3650) {
                return s.journeyCustomDaysInvalid;
              }
              return null;
            },
          ),
        ],
      ],
    );

    final preferencesCard = DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surfaceContainerLow,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: context.palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.journeySetupPreferencesTitle,
              style: context.sectionTitle,
            ),
            const SizedBox(height: SnaparaSpace.sm),
            if (widget.editing == null) ...[
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime(now.year - 1, now.month, now.day),
                    lastDate: DateTime(now.year, now.month + 3, now.day),
                  );
                  if (picked != null && mounted) {
                    setState(() => _startDate = picked);
                  }
                },
                borderRadius: SnaparaShape.control,
                splashFactory: NoSplash.splashFactory,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: SnaparaSpace.minTarget,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.journeyStartDateLabel,
                          style: context.readingText,
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.sm),
                      Text(
                        startDateLabel,
                        style: context.secondaryText.copyWith(
                          color: context.palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.xs),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: context.palette.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SnaparaDivider(),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SnaparaSpace.minTarget,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.journeyTargetDurationLabel,
                      style: context.readingText,
                    ),
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Text(
                    durationSummary,
                    style: context.secondaryText.copyWith(
                      color: context.palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SnaparaDivider(),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SnaparaSpace.minTarget,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.journeyDailyCheckInLabel,
                      style: context.readingText,
                    ),
                  ),
                  if (_dailyCheckIn)
                    InkWell(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _checkInTime,
                        );
                        if (picked != null && mounted) {
                          setState(() => _checkInTime = picked);
                        }
                      },
                      borderRadius: SnaparaShape.control,
                      splashFactory: NoSplash.splashFactory,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: SnaparaSpace.minTarget,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaSpace.sm,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              formattedReminderTime,
                              style: context.secondaryText.copyWith(
                                color: context.palette.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Switch.adaptive(
                    value: _dailyCheckIn,
                    activeTrackColor: context.palette.primary,
                    onChanged: (value) =>
                        setState(() => _dailyCheckIn = value),
                  ),
                ],
              ),
            ),
            if (widget.editing == null && widget.progress != null) ...[
              if (!(widget.preferences?.hideWeightTracking ?? false)) ...[
                const SnaparaDivider(),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaField(
                  label: s.journeyStartingWeightOptional(
                    DomainLabels.weightUnitName(
                      widget.preferences?.weightUnit ?? WeightUnit.kg,
                    ),
                  ),
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (_) =>
                      _parsedWeightGrams() == -1
                          ? s.weightOptionalValidationError
                          : null,
                ),
              ],
              const SizedBox(height: SnaparaSpace.md),
              if ((widget.preferences?.lengthUnit ?? LengthUnit.cm) ==
                  LengthUnit.ftIn)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SnaparaField(
                        label: s.unitsFeetLabel,
                        controller: _heightFeetCtrl,
                        keyboardType: TextInputType.number,
                        validator: (_) => _parsedHeightMm() == -1
                            ? s.heightOptionalValidationError
                            : null,
                      ),
                    ),
                    const SizedBox(width: SnaparaSpace.sm),
                    Expanded(
                      child: SnaparaField(
                        label: s.unitsInchesLabel,
                        controller: _heightInchesCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (_) => _parsedHeightMm() == -1
                            ? s.heightOptionalValidationError
                            : null,
                      ),
                    ),
                  ],
                )
              else
                SnaparaField(
                  label: s.journeyHeightOptional(
                    DomainLabels.lengthUnitName(
                      widget.preferences?.lengthUnit ?? LengthUnit.cm,
                    ),
                  ),
                  controller: _heightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (_) => _parsedHeightMm() == -1
                      ? s.heightOptionalValidationError
                      : null,
                ),
            ],
          ],
        ),
      ),
    );

    final privacyNoteCard = DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surfaceContainerLow,
        borderRadius: SnaparaShape.surface,
        border: Border.all(
          color: context.palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.journeyPrivacyPlanNoteTitle,
              style: context.sectionTitle,
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isPro
                            ? s.journeyProUnlimitedActive
                            : s.journeyFreePlanOneActive,
                        style: context.readingText,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isPro
                            ? s.journeyTierComparison
                            : s.journeyProFeaturesAvailable,
                        style: context.secondaryText.copyWith(
                          color: context.palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: context.palette.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final ctaLabel = widget.editing == null
        ? s.journeyStartAction
        : s.saveAction;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final error = widget.controller.error;
        final errorText = switch (error) {
          StorageFailure.limit => s.journeyFreeLimitNotice,
          StorageFailure.invalidMedia => s.fieldRequiredError,
          null => null,
          _ => s.workspaceErrorBody,
        };
        return Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.inModalSheet && widget.editing == null) ...[
                Center(
                  child: Column(
                    children: [
                      const SnaparaBrandMark(size: 40),
                      const SizedBox(height: SnaparaSpace.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: context.palette.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            s.journeyEncryptedVaultLabel,
                            style: context.metadata.copyWith(
                              color: context.palette.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
              ],
              if (widget.inModalSheet)
                detailsFields
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.palette.surfaceContainerLow,
                    borderRadius: SnaparaShape.surface,
                    border: Border.all(
                      color: context.palette.outlineVariant.withValues(
                        alpha: 0.65,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(SnaparaSpace.lg),
                    child: detailsFields,
                  ),
                ),
              if (!widget.inModalSheet) ...[
                const SizedBox(height: SnaparaSpace.md),
                preferencesCard,
                const SizedBox(height: SnaparaSpace.md),
                privacyNoteCard,
              ],
              if (errorText != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                Semantics(
                  liveRegion: true,
                  child: SnaparaSurface(
                    child: Text(errorText, style: context.readingText),
                  ),
                ),
              ],
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaAction(
                label: ctaLabel,
                onPressed: _saving ? null : _submit,
              ),
              if (!widget.inModalSheet) ...[
                const SizedBox(height: SnaparaSpace.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: context.palette.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      s.captureEncryptedBadge,
                      style: context.metadata.copyWith(
                        color: context.palette.onSurfaceVariant,
                      ),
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

class _JourneyOptionPill extends StatelessWidget {
  const _JourneyOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? context.palette.primary
        : context.palette.surfaceContainerHigh;
    final foreground = selected
        ? context.palette.onPrimary
        : context.palette.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.lg,
                vertical: SnaparaSpace.sm,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: context.secondaryText.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
