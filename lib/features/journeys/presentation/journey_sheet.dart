import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../private_storage/domain/private_storage.dart';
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
    this.inModalSheet = false,
    this.onCompleted,
    super.key,
  });

  final JourneyController controller;
  final bool isPro;
  final Journey? editing;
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
  late JourneyGoalType _goal =
      widget.editing?.goalType ?? JourneyGoalType.strength;
  late _DurationPreset _durationPreset;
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
    super.dispose();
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
    if (editing == null) {
      final created = await widget.controller.createJourney(
        title: _title.text.trim(),
        goalType: _goal,
        startedAt: DateTime.now(),
        durationDays: durationDays,
        isPro: widget.isPro,
      );
      ok = created != null;
    } else {
      ok = await widget.controller.updateJourney(
        id: editing.id,
        title: _title.text.trim(),
        goalType: _goal,
        durationDays: durationDays,
      );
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

    final cardFields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.inModalSheet) ...[
          SnaparaHeading(s.journeyCreateCardTitle),
          const SizedBox(height: SnaparaSpace.lg),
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
        const SizedBox(height: SnaparaSpace.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 2),
              child: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: context.palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: SnaparaSpace.sm),
            Expanded(
              child: Text(
                s.journeyTierComparison,
                style: context.secondaryText.copyWith(fontSize: 12.5),
              ),
            ),
          ],
        ),
      ],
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
              if (widget.inModalSheet)
                cardFields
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
                    child: cardFields,
                  ),
                ),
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
