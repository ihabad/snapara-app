import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/mirror_models.dart';

String localizedMirrorCategoryLabel(
  AppLocalizations s,
  MirrorHabitCategory category,
) => switch (category) {
  MirrorHabitCategory.nutrition => s.mirrorHabitCategoryNutrition,
  MirrorHabitCategory.exercise => s.mirrorHabitCategoryExercise,
  MirrorHabitCategory.dailySteps => s.mirrorHabitCategorySteps,
  MirrorHabitCategory.waterIntake => s.mirrorHabitCategoryWater,
  MirrorHabitCategory.sleep => s.mirrorHabitCategorySleep,
};

IconData mirrorCategoryIcon(MirrorHabitCategory category) => switch (category) {
  MirrorHabitCategory.nutrition => Icons.restaurant_outlined,
  MirrorHabitCategory.exercise => Icons.fitness_center_outlined,
  MirrorHabitCategory.dailySteps => Icons.directions_walk_rounded,
  MirrorHabitCategory.waterIntake => Icons.water_drop_outlined,
  MirrorHabitCategory.sleep => Icons.bedtime_outlined,
};

/// Screen 27 — Review AI-Organized Habits.
/// Displays every extracted draft with its category pill, explicitly flags
/// missing quantities/details without ever fabricating values, supports
/// per-item editing and removal, and returns the user-confirmed list.
Future<List<MirrorHabitDraft>?> showHabitReviewSheet(
  BuildContext context, {
  required List<MirrorHabitDraft> initialDrafts,
}) => showSnaparaSheet<List<MirrorHabitDraft>>(
  context,
  title: AppLocalizations.of(context).mirrorReviewTitle,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) =>
      _HabitReviewSheetBody(initialDrafts: initialDrafts),
);

class _HabitReviewSheetBody extends StatefulWidget {
  const _HabitReviewSheetBody({required this.initialDrafts});

  final List<MirrorHabitDraft> initialDrafts;

  @override
  State<_HabitReviewSheetBody> createState() => _HabitReviewSheetBodyState();
}

class _HabitReviewSheetBodyState extends State<_HabitReviewSheetBody> {
  late List<MirrorHabitDraft> _drafts = List<MirrorHabitDraft>.from(
    widget.initialDrafts,
  );
  String? _editingId;
  MirrorHabitCategory _editCategory = MirrorHabitCategory.nutrition;
  final TextEditingController _editDescription = TextEditingController();
  final TextEditingController _editQuantity = TextEditingController();

  @override
  void dispose() {
    _editDescription.dispose();
    _editQuantity.dispose();
    super.dispose();
  }

  void _startEditing(MirrorHabitDraft draft) {
    setState(() {
      _editingId = draft.id;
      _editCategory = draft.category;
      _editDescription.text = draft.description;
      _editQuantity.text = draft.quantityNote ?? '';
    });
  }

  void _commitEdit() {
    final id = _editingId;
    if (id == null) return;
    final desc = _editDescription.text.trim();
    if (desc.isEmpty) return;
    final qty = _editQuantity.text.trim();
    setState(() {
      _drafts = [
        for (final item in _drafts)
          if (item.id == id)
            item.copyWith(
              category: _editCategory,
              description: desc,
              quantityNote: qty.isEmpty ? null : qty,
              clearQuantityNote: qty.isEmpty,
              explicitQuantityFound: qty.isNotEmpty
                  ? true
                  : item.explicitQuantityFound,
            )
          else
            item,
      ];
      _editingId = null;
    });
  }

  void _removeItem(String id) {
    setState(() {
      _drafts.removeWhere((d) => d.id == id);
      if (_editingId == id) _editingId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final hasMissing = _drafts.any((d) => d.needsDetails);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.mirrorReviewSubtitle, style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.md),
        if (hasMissing) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainer,
              borderRadius: SnaparaShape.control,
              border: Border.all(color: context.hairlineColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SnaparaSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: context.accentInk,
                  ),
                  const SizedBox(width: SnaparaSpace.sm),
                  Expanded(
                    child: Text(
                      s.mirrorReviewMissingDetailsBanner,
                      style: context.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
        ],
        if (_drafts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SnaparaSpace.lg),
            child: Text(
              s.mirrorReviewEmptyNotice,
              textAlign: TextAlign.center,
              style: context.secondaryText,
            ),
          )
        else
          for (final draft in _drafts) ...[
            _DraftHabitCard(
              draft: draft,
              isEditing: _editingId == draft.id,
              editCategory: _editCategory,
              editDescription: _editDescription,
              editQuantity: _editQuantity,
              onCategoryChanged: (next) => setState(() => _editCategory = next),
              onStartEdit: () => _startEditing(draft),
              onCommitEdit: _commitEdit,
              onCancelEdit: () => setState(() => _editingId = null),
              onRemove: () => _removeItem(draft.id),
            ),
            const SizedBox(height: SnaparaSpace.sm + 2),
          ],
        const SizedBox(height: SnaparaSpace.md),
        SnaparaAction(
          label: s.mirrorReviewSaveAction,
          onPressed: _drafts.isEmpty
              ? null
              : () => Navigator.of(
                  context,
                ).pop(List<MirrorHabitDraft>.unmodifiable(_drafts)),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        SnaparaAction(
          label: s.mirrorDurationCancel,
          kind: SnaparaActionStyle.secondary,
          outlined: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _DraftHabitCard extends StatelessWidget {
  const _DraftHabitCard({
    required this.draft,
    required this.isEditing,
    required this.editCategory,
    required this.editDescription,
    required this.editQuantity,
    required this.onCategoryChanged,
    required this.onStartEdit,
    required this.onCommitEdit,
    required this.onCancelEdit,
    required this.onRemove,
  });

  final MirrorHabitDraft draft;
  final bool isEditing;
  final MirrorHabitCategory editCategory;
  final TextEditingController editDescription;
  final TextEditingController editQuantity;
  final ValueChanged<MirrorHabitCategory> onCategoryChanged;
  final VoidCallback onStartEdit;
  final VoidCallback onCommitEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: SnaparaShape.card,
        border: Border.all(color: context.hairlineColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnaparaSpace.lg),
        child: isEditing
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.mirrorReviewCategoryLabel,
                    style: context.metadata.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.xs),
                  Wrap(
                    spacing: SnaparaSpace.xs,
                    runSpacing: SnaparaSpace.xs,
                    children: [
                      for (final cat in MirrorHabitCategory.values)
                        ChoiceChip(
                          label: Text(localizedMirrorCategoryLabel(s, cat)),
                          selected: editCategory == cat,
                          onSelected: (_) => onCategoryChanged(cat),
                          selectedColor: AppTheme.brandAccent,
                          labelStyle: context.metadata.copyWith(
                            fontWeight: FontWeight.w600,
                            color: editCategory == cat
                                ? AppTheme.pureBlack
                                : palette.onSurface,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                  SnaparaField(
                    label: s.mirrorReviewDescriptionLabel,
                    controller: editDescription,
                    externalLabel: true,
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                  SnaparaField(
                    label: s.mirrorReviewQuantityLabel,
                    hintText: s.mirrorReviewQuantityHint,
                    controller: editQuantity,
                    externalLabel: true,
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: SnaparaAction(
                          label: s.mirrorDurationApply,
                          onPressed: onCommitEdit,
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.sm),
                      Expanded(
                        child: SnaparaAction(
                          label: s.mirrorDurationCancel,
                          kind: SnaparaActionStyle.secondary,
                          outlined: true,
                          onPressed: onCancelEdit,
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: SnaparaSpace.xs,
                    runSpacing: SnaparaSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.surfaceContainerHigh,
                          borderRadius: SnaparaShape.pill,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mirrorCategoryIcon(draft.category),
                                size: 14,
                                color: palette.onSurface,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                localizedMirrorCategoryLabel(s, draft.category),
                                style: context.metadata.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: palette.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (draft.quantityNote != null &&
                          draft.quantityNote!.trim().isNotEmpty)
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
                              draft.quantityNote!,
                              style: context.metadata.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.pureBlack,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.sm),
                  Text(draft.description, style: context.cardTitle),
                  if (draft.needsDetails) ...[
                    const SizedBox(height: SnaparaSpace.xs + 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: palette.error,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            s.mirrorReviewMissingDetailsBadge,
                            style: context.metadata.copyWith(
                              fontWeight: FontWeight.w600,
                              color: palette.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: SnaparaSpace.sm),
                  Wrap(
                    spacing: SnaparaSpace.sm,
                    children: [
                      TextButton.icon(
                        onPressed: onStartEdit,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            SnaparaSpace.minTarget,
                            SnaparaSpace.minTarget,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text(s.mirrorReviewEditItem),
                      ),
                      TextButton.icon(
                        onPressed: onRemove,
                        style: TextButton.styleFrom(
                          foregroundColor: palette.error,
                          minimumSize: const Size(
                            SnaparaSpace.minTarget,
                            SnaparaSpace.minTarget,
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        label: Text(s.mirrorReviewRemoveItem),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
