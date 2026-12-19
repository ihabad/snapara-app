import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/studio_models.dart';

/// Outcome returned by Screen 37 (Custom Date Range sheet).
final class CustomReportRangeSelection {
  const CustomReportRangeSelection.custom({
    required this.start,
    required this.end,
  }) : quickPreset = null;

  const CustomReportRangeSelection.preset(ReportRangePreset preset)
    : quickPreset = preset,
      start = null,
      end = null;

  final ReportRangePreset? quickPreset;
  final DateTime? start;
  final DateTime? end;
}

/// Screen 37 — Custom Date Range sheet with explicit Start Date & End Date
/// selection, validation (End >= Start, non-future), `90d` and `All` quick
/// presets, and Apply / Cancel controls.
Future<CustomReportRangeSelection?> showCustomReportRangeSheet(
  BuildContext context, {
  required DateTime initialStart,
  required DateTime initialEnd,
  DateTime? nowOverride,
}) => showSnaparaSheet<CustomReportRangeSelection>(
  context,
  title: AppLocalizations.of(context).reportsCustomRangeTitle,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) => _CustomReportRangeBody(
    initialStart: initialStart,
    initialEnd: initialEnd,
    now: nowOverride ?? DateTime.now(),
  ),
);

class _CustomReportRangeBody extends StatefulWidget {
  const _CustomReportRangeBody({
    required this.initialStart,
    required this.initialEnd,
    required this.now,
  });

  final DateTime initialStart;
  final DateTime initialEnd;
  final DateTime now;

  @override
  State<_CustomReportRangeBody> createState() => _CustomReportRangeBodyState();
}

class _CustomReportRangeBodyState extends State<_CustomReportRangeBody> {
  late DateTime _start = DateTime(
    widget.initialStart.year,
    widget.initialStart.month,
    widget.initialStart.day,
  );
  late DateTime _end = DateTime(
    widget.initialEnd.year,
    widget.initialEnd.month,
    widget.initialEnd.day,
  );
  String? _validationError;

  DateTime get _today =>
      DateTime(widget.now.year, widget.now.month, widget.now.day);

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: _today,
      initialDate: current.isAfter(_today) ? _today : current,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = DateTime(picked.year, picked.month, picked.day);
      } else {
        _end = DateTime(picked.year, picked.month, picked.day);
      }
      _validationError = _validate();
    });
  }

  void _shiftDate({required bool isStart, required int deltaDays}) {
    setState(() {
      if (isStart) {
        _start = _start.add(Duration(days: deltaDays));
      } else {
        _end = _end.add(Duration(days: deltaDays));
      }
      _validationError = _validate();
    });
  }

  String? _validate() {
    final s = AppLocalizations.of(context);
    if (_start.isAfter(_today) || _end.isAfter(_today)) {
      return s.reportsCustomRangeFutureError;
    }
    if (_end.isBefore(_start)) {
      return s.reportsCustomRangeInvalidOrder;
    }
    return null;
  }

  void _apply() {
    final err = _validate();
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    Navigator.of(context).pop(
      CustomReportRangeSelection.custom(
        start: _start.toUtc(),
        end: DateTime(_end.year, _end.month, _end.day, 23, 59, 59).toUtc(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.reportsCustomRangeSubtitle, style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.md),
        Text(
          s.reportsQuickPresetsLabel,
          style: context.metadata.copyWith(
            fontWeight: FontWeight.w600,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Wrap(
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.sm,
          children: [
            _QuickPresetChip(
              label: s.reportsRange90d,
              onTap: () => Navigator.of(context).pop(
                const CustomReportRangeSelection.preset(
                  ReportRangePreset.last90Days,
                ),
              ),
            ),
            _QuickPresetChip(
              label: s.reportsRangeAll,
              onTap: () => Navigator.of(context).pop(
                const CustomReportRangeSelection.preset(
                  ReportRangePreset.sinceStart,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        _DateRowCard(
          label: s.reportsStartDateLabel,
          formattedDate: DateFormat.yMMMd(locale).format(_start),
          onPick: () => _pickDate(isStart: true),
          onPrevDay: () => _shiftDate(isStart: true, deltaDays: -1),
          onNextDay: () => _shiftDate(isStart: true, deltaDays: 1),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        _DateRowCard(
          label: s.reportsEndDateLabel,
          formattedDate: DateFormat.yMMMd(locale).format(_end),
          onPick: () => _pickDate(isStart: false),
          onPrevDay: () => _shiftDate(isStart: false, deltaDays: -1),
          onNextDay: () => _shiftDate(isStart: false, deltaDays: 1),
        ),
        if (_validationError != null) ...[
          const SizedBox(height: SnaparaSpace.sm),
          Text(
            _validationError!,
            style: context.metadata.copyWith(color: palette.error),
          ),
        ],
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

class _DateRowCard extends StatelessWidget {
  const _DateRowCard({
    required this.label,
    required this.formattedDate,
    required this.onPick,
    required this.onPrevDay,
    required this.onNextDay,
  });

  final String label;
  final String formattedDate;
  final VoidCallback onPick;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaShape.control,
        side: BorderSide(color: context.hairlineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaSpace.md,
          vertical: SnaparaSpace.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onPick,
                splashFactory: NoSplash.splashFactory,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: SnaparaSpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: context.metadata.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: context.cardTitle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: '$label -1d',
              onPressed: onPrevDay,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              tooltip: '$label +1d',
              onPressed: onNextDay,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPresetChip extends StatelessWidget {
  const _QuickPresetChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: SnaparaShape.pill,
        side: BorderSide(color: context.hairlineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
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
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.pureWhite
                      : palette.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
