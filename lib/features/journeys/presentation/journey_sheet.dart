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
      ? AppLocalizations.of(context).journeyCreateAction
      : AppLocalizations.of(context).journeyEditAction,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (_) => _JourneyEditorBody(
    controller: controller,
    isPro: isPro,
    editing: editing,
  ),
);

class _JourneyEditorBody extends StatefulWidget {
  const _JourneyEditorBody({
    required this.controller,
    required this.isPro,
    this.editing,
  });

  final JourneyController controller;
  final bool isPro;
  final Journey? editing;

  @override
  State<_JourneyEditorBody> createState() => _JourneyEditorBodyState();
}

class _JourneyEditorBodyState extends State<_JourneyEditorBody> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.editing?.title ?? '',
  );
  late JourneyGoalType _goal =
      widget.editing?.goalType ?? JourneyGoalType.fitness;
  late int? _durationDays = widget.editing?.durationDays ?? 90;
  bool _saving = false;

  static const _durationChoices = <int?>[30, 60, 90, 180, 365, null];

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final editing = widget.editing;
    final bool ok;
    if (editing == null) {
      final created = await widget.controller.createJourney(
        title: _title.text.trim(),
        goalType: _goal,
        startedAt: DateTime.now(),
        durationDays: _durationDays,
        isPro: widget.isPro,
      );
      ok = created != null;
    } else {
      ok = await widget.controller.updateJourney(
        id: editing.id,
        title: _title.text.trim(),
        goalType: _goal,
        durationDays: _durationDays,
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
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
            label: s.journeyTitleLabel,
            controller: _title,
            action: TextInputAction.done,
            validator: (value) => (value == null || value.trim().isEmpty)
                ? s.fieldRequiredError
                : null,
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(s.journeyGoalLabel),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (final goal in JourneyGoalType.values)
                SnaparaAction(
                  label: DomainLabels.goalType(s, goal),
                  kind: _goal == goal
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _goal = goal),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(s.journeyDurationLabel),
          const SizedBox(height: SnaparaSpace.sm),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              for (final days in _durationChoices)
                SnaparaAction(
                  label: days == null
                      ? s.journeyDurationOpenEnded
                      : s.journeyDurationDays(days),
                  kind: _durationDays == days
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _durationDays = days),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.saveAction,
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }
}
