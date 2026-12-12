import 'package:intl/intl.dart';

import '../../settings/domain/app_preferences.dart';
import 'progress_records.dart';

typedef WeightHistorySummary = ({
  int startGrams,
  int latestGrams,
  int deltaGrams,
  double percentChange,
  List<double> movingAverageGrams,
});

abstract final class UnitConverter {
  static const int minWeightGrams = 20000;
  static const int maxWeightGrams = 400000;
  static const int gentleDailyDeltaGrams = 5000;
  static const int minMeasurementMm = 10;
  static const int maxMeasurementMm = 3000;
  static const int minHeightMm = 500;
  static const int maxHeightMm = 2800;

  static const double gramsPerPound = 453.59237;
  static const double mmPerInch = 25.4;

  static double gramsToKg(int grams) => grams / 1000.0;
  static double gramsToLb(int grams) => grams / gramsPerPound;

  static int? kgToGrams(double kg) {
    final grams = (kg * 1000.0).round();
    if (grams < minWeightGrams || grams > maxWeightGrams) return null;
    return grams;
  }

  static int? lbToGrams(double lb) {
    final grams = (lb * gramsPerPound).round();
    if (grams < minWeightGrams || grams > maxWeightGrams) return null;
    return grams;
  }

  static int? parseWeightInputToGrams(String raw, WeightUnit unit) {
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return switch (unit) {
      WeightUnit.kg => kgToGrams(parsed),
      WeightUnit.lb => lbToGrams(parsed),
      // Stone+lb or lb+oz input supports decimal st/lb or convert via lb.
      WeightUnit.stLb => lbToGrams(parsed * 14.0),
      WeightUnit.lbOz => lbToGrams(parsed),
    };
  }

  static String weightInputInitialValue(int grams, WeightUnit unit) =>
      switch (unit) {
        WeightUnit.kg => gramsToKg(grams).toStringAsFixed(1),
        WeightUnit.lb || WeightUnit.lbOz => gramsToLb(grams).toStringAsFixed(1),
        WeightUnit.stLb => (gramsToLb(grams) / 14.0).toStringAsFixed(1),
      };

  static double weightStepAmount(WeightUnit unit, double step) => step;

  static double weightDisplayScalar(int grams, WeightUnit unit) => switch (unit) {
    WeightUnit.kg => gramsToKg(grams),
    WeightUnit.lb || WeightUnit.lbOz => gramsToLb(grams),
    WeightUnit.stLb => gramsToLb(grams) / 14.0,
  };

  static String formatWeight(
    int grams,
    WeightUnit unit, {
    String? locale,
  }) {
    final numFmt = NumberFormat('0.0', locale);
    switch (unit) {
      case WeightUnit.kg:
        return '${numFmt.format(gramsToKg(grams))} kg';
      case WeightUnit.lb:
        return '${numFmt.format(gramsToLb(grams))} lb';
      case WeightUnit.stLb:
        final totalLb = gramsToLb(grams);
        final stones = totalLb ~/ 14;
        final remLb = totalLb - (stones * 14);
        return '$stones st ${numFmt.format(remLb)} lb';
      case WeightUnit.lbOz:
        final totalOz = gramsToLb(grams) * 16.0;
        final lb = totalOz ~/ 16;
        final oz = (totalOz - (lb * 16)).round();
        return '$lb lb $oz oz';
    }
  }

  static String formatWeightDelta(
    int deltaGrams,
    WeightUnit unit, {
    String? locale,
  }) {
    if (deltaGrams == 0) return formatWeight(0, unit, locale: locale);
    final sign = deltaGrams > 0 ? '+' : '-';
    final abs = deltaGrams.abs();
    final numFmt = NumberFormat('0.0', locale);
    return switch (unit) {
      WeightUnit.kg => '$sign${numFmt.format(gramsToKg(abs))} kg',
      WeightUnit.lb || WeightUnit.lbOz =>
        '$sign${numFmt.format(gramsToLb(abs))} lb',
      WeightUnit.stLb =>
        '$sign${numFmt.format(gramsToLb(abs))} lb',
    };
  }

  static String unitShortLabel(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
    WeightUnit.stLb => 'st · lb',
    WeightUnit.lbOz => 'lb · oz',
  };

  static String lengthUnitShortLabel(LengthUnit unit) => switch (unit) {
    LengthUnit.cm => 'cm',
    LengthUnit.inch => 'in',
    LengthUnit.ftIn => 'ft · in',
  };

  static double mmToCm(int mm) => mm / 10.0;
  static double mmToInches(int mm) => mm / mmPerInch;

  static ({int feet, double inches}) splitMmToFeetInches(int mm) {
    final totalInches = mmToInches(mm);
    var feet = totalInches ~/ 12;
    var remInches = ((totalInches - (feet * 12)) * 10.0).round() / 10.0;
    if (remInches >= 12.0) {
      feet += 1;
      remInches = 0.0;
    }
    if (remInches < 0) remInches = 0.0;
    return (feet: feet, inches: remInches);
  }

  static int? parseFeetInchesToMm(
    int feet,
    double inches, {
    bool heightRange = false,
  }) {
    if (feet < 0 || inches.isNaN || inches.isInfinite || inches < 0 || inches >= 12.0) {
      return null;
    }
    final mm = ((feet * 12.0 + inches) * mmPerInch).round();
    final minMm = heightRange ? minHeightMm : minMeasurementMm;
    final maxMm = heightRange ? maxHeightMm : maxMeasurementMm;
    if (mm < minMm || mm > maxMm) return null;
    return mm;
  }

  static int? parseLengthInputToMm(
    String raw,
    LengthUnit unit, {
    bool heightRange = false,
  }) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final minMm = heightRange ? minHeightMm : minMeasurementMm;
    final maxMm = heightRange ? maxHeightMm : maxMeasurementMm;
    if (unit == LengthUnit.ftIn) {
      final compound = RegExp(
        r"""^\s*(\d+)\s*(?:ft|')\s*(\d+(?:\.\d+)?)\s*(?:in|")?\s*$""",
        caseSensitive: false,
      ).firstMatch(normalized);
      if (compound != null) {
        final feet = int.tryParse(compound.group(1)!);
        final inches = double.tryParse(compound.group(2)!);
        if (feet == null || inches == null) return null;
        return parseFeetInchesToMm(feet, inches, heightRange: heightRange);
      }
      final spaced = RegExp(r'^\s*(\d+)\s+(\d+(?:\.\d+)?)\s*$').firstMatch(
        normalized,
      );
      if (spaced != null) {
        final feet = int.tryParse(spaced.group(1)!);
        final inches = double.tryParse(spaced.group(2)!);
        if (feet == null || inches == null) return null;
        return parseFeetInchesToMm(feet, inches, heightRange: heightRange);
      }
    }
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    final mm = switch (unit) {
      LengthUnit.cm => (parsed * 10.0).round(),
      LengthUnit.inch => (parsed * mmPerInch).round(),
      LengthUnit.ftIn => (parsed * 12.0 * mmPerInch).round(),
    };
    if (mm < minMm || mm > maxMm) return null;
    return mm;
  }

  static String lengthInputInitialValue(int mm, LengthUnit unit) =>
      switch (unit) {
        LengthUnit.cm => mmToCm(mm).toStringAsFixed(1),
        LengthUnit.inch => mmToInches(mm).toStringAsFixed(1),
        LengthUnit.ftIn =>
          () {
            final parts = splitMmToFeetInches(mm);
            return '${parts.feet} ${parts.inches.toStringAsFixed(1)}';
          }(),
      };

  static String formatLength(int mm, LengthUnit unit, {String? locale}) {
    final numFmt = NumberFormat('0.0', locale);
    return switch (unit) {
      LengthUnit.cm => '${numFmt.format(mmToCm(mm))} cm',
      LengthUnit.inch => '${numFmt.format(mmToInches(mm))} in',
      LengthUnit.ftIn =>
        () {
          final parts = splitMmToFeetInches(mm);
          return '${parts.feet} ft ${numFmt.format(parts.inches)} in';
        }(),
    };
  }

  static String formatLengthDelta(int deltaMm, LengthUnit unit, {String? locale}) {
    final sign = deltaMm > 0 ? '+' : (deltaMm < 0 ? '-' : '');
    final abs = deltaMm.abs();
    final numFmt = NumberFormat('0.0', locale);
    return switch (unit) {
      LengthUnit.cm => '$sign${numFmt.format(mmToCm(abs))} cm',
      LengthUnit.inch || LengthUnit.ftIn =>
        '$sign${numFmt.format(mmToInches(abs))} in',
    };
  }

  static WeightHistorySummary? summarizeWeightHistory(
    List<WeightRecord> orderedRecords,
  ) {
    if (orderedRecords.isEmpty) return null;
    final start = orderedRecords.first.weightGrams;
    final latest = orderedRecords.last.weightGrams;
    final delta = latest - start;
    final pct = start == 0 ? 0.0 : (delta / start) * 100.0;
    final movingAvg = <double>[];
    for (var i = 0; i < orderedRecords.length; i++) {
      final currentDay = orderedRecords[i].recordedAt;
      final cutoff = currentDay.subtract(const Duration(days: 7));
      var sum = 0.0;
      var count = 0;
      for (var j = i; j >= 0; j--) {
        if (orderedRecords[j].recordedAt.isBefore(cutoff)) break;
        sum += orderedRecords[j].weightGrams;
        count++;
      }
      movingAvg.add(sum / count);
    }
    return (
      startGrams: start,
      latestGrams: latest,
      deltaGrams: delta,
      percentChange: pct,
      movingAverageGrams: movingAvg,
    );
  }

  static bool exceedsGentleDailyDelta(
    List<WeightRecord> records,
    DateTime targetDate,
    int newGrams, {
    String? editingId,
  }) {
    WeightRecord? closestPrior;
    for (final item in records) {
      if (item.id == editingId) continue;
      final dayDiff = (targetDate.difference(item.recordedAt).inHours).abs();
      if (dayDiff <= 36) {
        closestPrior = item;
      }
    }
    if (closestPrior == null) return false;
    return (newGrams - closestPrior.weightGrams).abs() > gentleDailyDeltaGrams;
  }
}
