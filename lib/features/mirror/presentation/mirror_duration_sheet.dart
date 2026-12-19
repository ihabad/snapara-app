import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/mirror_models.dart';

/// Formats a transformation simulation horizon clearly in days (and years+days
/// when beyond one year), distinct from video playback durations.
String formatMirrorHorizonLabel(AppLocalizations s, int days) {
  if (days <= 365) return s.mirrorHorizonDays(days);
  final years = days ~/ 365;
  final rem = days % 365;
  return '${s.mirrorHorizonDays(days)} (${s.mirrorHorizonYearsDays(years, rem)})';
}

/// Screen 24 — Custom Transformation Duration picker.
/// Supports presets (30, 60, 90, 180, 365 days) and custom horizons beyond
/// 1 year (`366–3650` days) with Apply and Cancel.
Future<int?> showMirrorDurationSheet(
  BuildContext context, {
  required int initialDays,
}) => showSnaparaSheet<int>(
  context,
  title: AppLocalizations.of(context).mirrorDurationSheetTitle,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) => _MirrorDurationSheetBody(initialDays: initialDays),
);

class _MirrorDurationSheetBody extends StatefulWidget {
  const _MirrorDurationSheetBody({required this.initialDays});

  final int initialDays;

  @override
  State<_MirrorDurationSheetBody> createState() =>
      _MirrorDurationSheetBodyState();
}

class _MirrorDurationSheetBodyState extends State<_MirrorDurationSheetBody> {
  late int _selectedDays = widget.initialDays;
  late bool _customMode = !MirrorHorizon.isPreset(widget.initialDays);
  late final TextEditingController _customController = TextEditingController(
    text: MirrorHorizon.isPreset(widget.initialDays)
        ? ''
        : widget.initialDays.toString(),
  );
  String? _validationError;

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _selectPreset(int days) {
    setState(() {
      _customMode = false;
      _selectedDays = days;
      _validationError = null;
    });
  }

  void _onCustomChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _customMode = true;
        _validationError = null;
      });
      return;
    }
    final parsed = int.tryParse(trimmed);
    setState(() {
      _customMode = true;
      if (parsed != null &&
          parsed >= MirrorHorizon.minCustomDays &&
          parsed <= MirrorHorizon.maxCustomDays) {
        _selectedDays = parsed;
        _validationError = null;
      } else {
        _validationError = AppLocalizations.of(
          context,
        ).mirrorDurationValidation;
      }
    });
  }

  void _apply() {
    final s = AppLocalizations.of(context);
    if (_customMode) {
      final parsed = int.tryParse(_customController.text.trim());
      if (parsed == null ||
          parsed < MirrorHorizon.minCustomDays ||
          parsed > MirrorHorizon.maxCustomDays) {
        setState(() => _validationError = s.mirrorDurationValidation);
        return;
      }
      Navigator.of(context).pop(parsed);
      return;
    }
    Navigator.of(context).pop(_selectedDays);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.mirrorDurationSheetSubtitle, style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.lg),
        Wrap(
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.sm,
          children: [
            for (final days in MirrorHorizon.presetDays)
              _HorizonChoicePill(
                label: s.mirrorHorizonDays(days),
                selected: !_customMode && _selectedDays == days,
                onTap: () => _selectPreset(days),
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        Text(
          s.mirrorDurationCustomLabel,
          style: context.secondaryText.copyWith(
            fontWeight: FontWeight.w600,
            color: palette.onSurface,
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs + 2),
        SnaparaField(
          label: s.mirrorDurationDaysFieldLabel,
          hintText: s.mirrorDurationDaysFieldHint,
          controller: _customController,
          keyboardType: TextInputType.number,
          externalLabel: true,
          onChanged: _onCustomChanged,
          onSubmitted: (_) => _apply(),
        ),
        if (_validationError != null) ...[
          const SizedBox(height: SnaparaSpace.xs),
          Text(
            _validationError!,
            style: context.metadata.copyWith(color: palette.error),
          ),
        ],
        const SizedBox(height: SnaparaSpace.lg),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            borderRadius: SnaparaShape.control,
            border: Border.all(color: context.hairlineColor),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.md,
              vertical: SnaparaSpace.sm + 2,
            ),
            child: Text(
              s.mirrorDurationSelectedSummary(
                formatMirrorHorizonLabel(s, _selectedDays),
              ),
              style: context.secondaryText.copyWith(
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaAction(label: s.mirrorDurationApply, onPressed: _apply),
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

class _HorizonChoicePill extends StatelessWidget {
  const _HorizonChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppTheme.brandAccent : palette.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.pill,
          side: BorderSide(
            color: selected ? AppTheme.brandAccent : context.hairlineColor,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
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
                    fontWeight: FontWeight.w600,
                    color: selected ? AppTheme.pureBlack : palette.onSurface,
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
