import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_preferences.dart';
import '../domain/progress_records.dart';
import '../domain/unit_converter.dart';

class WeightTrendChart extends StatelessWidget {
  const WeightTrendChart({
    required this.records,
    required this.movingAverageGrams,
    required this.unit,
    required this.percentageMode,
    required this.selectedIndex,
    required this.onSelectIndex,
    super.key,
  });

  final List<WeightRecord> records;
  final List<double> movingAverageGrams;
  final WeightUnit unit;
  final bool percentageMode;
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    if (records.isEmpty) return const SizedBox.shrink();

    if (context.expandedText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (idx, rec) in records.indexed)
            SnaparaRow(
              icon: idx == selectedIndex
                  ? Icons.radio_button_checked_rounded
                  : Icons.circle_outlined,
              title: _valueText(rec, records.first, locale),
              subtitle: DateFormat.MMMd(locale).format(rec.recordedAt),
              onTap: () => onSelectIndex(idx),
            ),
        ],
      );
    }

    final safeIdx = selectedIndex.clamp(0, records.length - 1);
    final selected = records[safeIdx];
    final dateText = DateFormat.yMMMd(locale).format(selected.recordedAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(dateText, style: context.metadata)),
            if (records.length > 1) ...[
              SnaparaIconButton(
                label: s.summaryStartLabel,
                icon: Icons.chevron_left_rounded,
                onPressed: safeIdx > 0
                    ? () => onSelectIndex(safeIdx - 1)
                    : null,
              ),
              SnaparaIconButton(
                label: s.summaryLatestLabel,
                icon: Icons.chevron_right_rounded,
                onPressed: safeIdx < records.length - 1
                    ? () => onSelectIndex(safeIdx + 1)
                    : null,
              ),
            ],
          ],
        ),
        const SizedBox(height: SnaparaSpace.xs),
        LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            onHorizontalDragUpdate: records.length <= 1
                ? null
                : (details) => _selectFromOffset(
                    details.localPosition.dx,
                    constraints.maxWidth,
                  ),
            onTapDown: records.length <= 1
                ? null
                : (details) => _selectFromOffset(
                    details.localPosition.dx,
                    constraints.maxWidth,
                  ),
            child: Semantics(
              label:
                  '$dateText, ${_valueText(selected, records.first, locale)}',
              child: SizedBox(
                height: 156,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WeightLinePainter(
                    records: records,
                    movingAverageGrams: movingAverageGrams,
                    percentageMode: percentageMode,
                    selectedIndex: safeIdx,
                    lineColor: context.accentInk,
                    avgColor: context.palette.onSurfaceVariant,
                    gridColor: context.palette.outlineVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (records.length == 1) ...[
          const SizedBox(height: SnaparaSpace.sm),
          Text(s.weightAddSecondHint, style: context.secondaryText),
        ],
      ],
    );
  }

  void _selectFromOffset(double dx, double width) {
    if (records.length <= 1 || width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final idx = (ratio * (records.length - 1)).round();
    onSelectIndex(idx);
  }

  String _valueText(WeightRecord record, WeightRecord first, String locale) {
    if (!percentageMode) {
      return UnitConverter.formatWeight(
        record.weightGrams,
        unit,
        locale: locale,
      );
    }
    final pct = first.weightGrams == 0
        ? 0.0
        : ((record.weightGrams - first.weightGrams) / first.weightGrams) *
              100.0;
    final sign = pct > 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(1)}%';
  }
}

class _WeightLinePainter extends CustomPainter {
  _WeightLinePainter({
    required this.records,
    required this.movingAverageGrams,
    required this.percentageMode,
    required this.selectedIndex,
    required this.lineColor,
    required this.avgColor,
    required this.gridColor,
  });

  final List<WeightRecord> records;
  final List<double> movingAverageGrams;
  final bool percentageMode;
  final int selectedIndex;
  final Color lineColor;
  final Color avgColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 12.0;
    const padY = 14.0;
    final w = math.max(1.0, size.width - padX * 2);
    final h = math.max(1.0, size.height - padY * 2);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.4)
      ..strokeWidth = 0.85;
    for (var i = 0; i <= 2; i++) {
      final y = padY + (h * i / 2);
      const dashWidth = 4.0;
      const dashGap = 4.0;
      var x = padX;
      while (x < size.width - padX) {
        final endX = math.min(x + dashWidth, size.width - padX);
        canvas.drawLine(Offset(x, y), Offset(endX, y), gridPaint);
        x += dashWidth + dashGap;
      }
    }

    // Subtle X-axis tick markers along bottom.
    final markerCount = math.min(6, math.max(3, records.length));
    for (var i = 0; i < markerCount; i++) {
      final mx = padX + (w * i / math.max(1, markerCount - 1));
      canvas.drawCircle(
        Offset(mx, size.height - 4),
        1.5,
        Paint()..color = gridColor.withValues(alpha: 0.65),
      );
    }

    final firstGrams = records.first.weightGrams.toDouble();
    final values = [
      for (final r in records)
        percentageMode
            ? (firstGrams == 0
                  ? 0.0
                  : ((r.weightGrams - firstGrams) / firstGrams) * 100.0)
            : r.weightGrams.toDouble(),
    ];
    final avgValues = [
      for (final avg in movingAverageGrams)
        percentageMode
            ? (firstGrams == 0 ? 0.0 : ((avg - firstGrams) / firstGrams) * 100.0)
            : avg,
    ];

    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if ((maxV - minV).abs() < 0.001) {
      minV -= 1.0;
      maxV += 1.0;
    } else {
      final pad = (maxV - minV) * 0.14;
      minV -= pad;
      maxV += pad;
    }

    Offset pointAt(int index, double v) {
      final x = records.length == 1
          ? padX + w / 2
          : padX + (index / (records.length - 1)) * w;
      final norm = (v - minV) / (maxV - minV);
      final y = padY + h * (1.0 - norm);
      return Offset(x, y);
    }

    // Baseline starting-value reference line.
    final startPoint = pointAt(0, values.first);
    canvas.drawLine(
      Offset(padX, startPoint.dy),
      Offset(size.width - padX, startPoint.dy),
      gridPaint..color = avgColor.withValues(alpha: 0.30),
    );

    if (records.length > 1) {
      // 7-day moving average subtle curve.
      final avgPath = Path()..moveTo(pointAt(0, avgValues.first).dx, pointAt(0, avgValues.first).dy);
      for (var i = 1; i < avgValues.length; i++) {
        final p = pointAt(i, avgValues[i]);
        avgPath.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        avgPath,
        Paint()
          ..color = avgColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      // Primary smooth curve + soft vertical gradient area under curve.
      final pts = [for (var i = 0; i < values.length; i++) pointAt(i, values[i])];
      final mainPath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final midX = (pts[i].dx + pts[i + 1].dx) / 2;
        mainPath.cubicTo(
          midX,
          pts[i].dy,
          midX,
          pts[i + 1].dy,
          pts[i + 1].dx,
          pts[i + 1].dy,
        );
      }
      final fillPath = Path.from(mainPath)
        ..lineTo(pts.last.dx, padY + h)
        ..lineTo(pts.first.dx, padY + h)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.28),
              lineColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(padX, padY, w, h)),
      );
      canvas.drawPath(
        mainPath,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
    }

    final sel = pointAt(selectedIndex, values[selectedIndex]);
    canvas.drawLine(
      Offset(sel.dx, padY),
      Offset(sel.dx, size.height - padY),
      Paint()
        ..color = avgColor.withValues(alpha: 0.4)
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      sel,
      10.0,
      Paint()..color = lineColor.withValues(alpha: 0.26),
    );
    canvas.drawCircle(sel, 5.2, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _WeightLinePainter oldDelegate) =>
      oldDelegate.records != records ||
      oldDelegate.percentageMode != percentageMode ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.lineColor != lineColor;
}
