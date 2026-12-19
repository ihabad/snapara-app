import 'dart:typed_data';

enum FoodScanOutcomeKind { estimated, unavailable, failed }

/// A single AI-estimated food candidate. Optional numeric/serving fields remain
/// strictly nullable so Snapara never invents quantities or calories.
final class FoodScanCandidate {
  const FoodScanCandidate({
    required this.name,
    this.servingNote,
    this.estimatedCalories,
    this.estimatedProteinGrams,
  });

  final String name;
  final String? servingNote;
  final int? estimatedCalories;
  final double? estimatedProteinGrams;
}

final class FoodScanResult {
  const FoodScanResult._({
    required this.kind,
    this.items = const [],
    this.isAiEstimate = false,
  });

  const FoodScanResult.estimated(List<FoodScanCandidate> items)
    : this._(
        kind: FoodScanOutcomeKind.estimated,
        items: items,
        isAiEstimate: true,
      );

  const FoodScanResult.unavailable()
    : this._(kind: FoodScanOutcomeKind.unavailable);

  const FoodScanResult.failed() : this._(kind: FoodScanOutcomeKind.failed);

  final FoodScanOutcomeKind kind;
  final List<FoodScanCandidate> items;
  final bool isAiEstimate;
}

/// Typed boundary for optional external AI meal estimation.
abstract interface class FoodScanEstimator {
  Future<FoodScanResult> analyzeMealPhoto(Uint8List imageBytes);
}

/// Honest production default when no remote food-analysis endpoint is connected.
/// Never invents quantities, calories, or macros.
final class UnavailableFoodScanEstimator implements FoodScanEstimator {
  const UnavailableFoodScanEstimator();

  @override
  Future<FoodScanResult> analyzeMealPhoto(Uint8List imageBytes) async =>
      const FoodScanResult.unavailable();
}
