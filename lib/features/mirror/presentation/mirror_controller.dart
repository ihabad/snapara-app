import 'package:flutter/foundation.dart';

import '../../settings/domain/app_preferences.dart';
import '../domain/mirror_models.dart';

enum MirrorSimulationStatus { idle, loading, ready, unavailable, failed }

/// Feature-owned state for Screens 21–27 (Mirror visualization, custom
/// transformation horizon, expandable Edit Habits, and AI-organized drafts).
final class MirrorController extends ChangeNotifier {
  MirrorController({
    this.simulator = const UnavailableMirrorSimulationService(),
    this.voiceTranscriber = const UnavailableHabitVoiceTranscriber(),
    this.habitOrganizer = const LocalHabitDraftOrganizer(),
  });

  final MirrorSimulationService simulator;
  final HabitVoiceTranscriber voiceTranscriber;
  final HabitAiOrganizer habitOrganizer;

  int _generation = 0;
  bool _disposed = false;
  int _horizonDays = MirrorHorizon.defaultDays;
  MirrorAvatarStyle _avatarStyle = MirrorAvatarStyle.balanced;
  MirrorCompareMode _compareMode = MirrorCompareMode.split;
  double _splitFraction = 0.5;
  bool _habitsExpanded = false;
  MirrorSimulationStatus _simulationStatus = MirrorSimulationStatus.idle;
  MirrorSimulationResult? _lastSimulation;

  int get horizonDays => _horizonDays;
  MirrorAvatarStyle get avatarStyle => _avatarStyle;
  MirrorCompareMode get compareMode => _compareMode;
  double get splitFraction => _splitFraction;
  bool get habitsExpanded => _habitsExpanded;
  MirrorSimulationStatus get simulationStatus => _simulationStatus;
  MirrorSimulationResult? get lastSimulation => _lastSimulation;

  void setHorizonDays(int days) {
    if (_disposed) return;
    final clamped = days.clamp(30, MirrorHorizon.maxCustomDays);
    if (clamped == _horizonDays) return;
    _horizonDays = clamped;
    // Invalidate previous horizon preview so stale outputs are never mislabeled.
    if (_lastSimulation != null && _lastSimulation!.horizonDays != clamped) {
      _lastSimulation = null;
      _simulationStatus = MirrorSimulationStatus.idle;
    }
    notifyListeners();
  }

  void setAvatarStyle(MirrorAvatarStyle style) {
    if (_disposed || _avatarStyle == style) return;
    _avatarStyle = style;
    notifyListeners();
  }

  void setCompareMode(MirrorCompareMode mode) {
    if (_disposed || _compareMode == mode) return;
    _compareMode = mode;
    notifyListeners();
  }

  void setSplitFraction(double value) {
    if (_disposed) return;
    final clamped = value.clamp(0.1, 0.9);
    if ((clamped - _splitFraction).abs() < 0.005) return;
    _splitFraction = clamped;
    notifyListeners();
  }

  void toggleHabitsExpanded([bool? expanded]) {
    if (_disposed) return;
    final next = expanded ?? !_habitsExpanded;
    if (next == _habitsExpanded) return;
    _habitsExpanded = next;
    notifyListeners();
  }

  /// Runs an opt-in AI future transformation preview.
  /// Callers must pass [hasExternalAiConsent] from `PreferencesController`; if
  /// false, no external simulator call is ever attempted.
  Future<MirrorSimulationResult?> requestSimulation({
    required bool hasExternalAiConsent,
    required MirrorExperienceMode experienceMode,
    required List<String> habitSummaries,
    Uint8List? currentPhotoBytes,
  }) async {
    if (_disposed || !hasExternalAiConsent) return null;
    final generation = ++_generation;
    _simulationStatus = MirrorSimulationStatus.loading;
    notifyListeners();

    try {
      final result = await simulator.generateSimulation(
        experienceMode: experienceMode,
        horizonDays: _horizonDays,
        habitSummaries: List<String>.unmodifiable(habitSummaries),
        currentPhotoBytes: currentPhotoBytes,
      );
      if (_disposed || generation != _generation) return null;
      _lastSimulation = result;
      _simulationStatus = switch (result.kind) {
        MirrorSimulationOutcomeKind.generated => MirrorSimulationStatus.ready,
        MirrorSimulationOutcomeKind.unavailable =>
          MirrorSimulationStatus.unavailable,
        MirrorSimulationOutcomeKind.failed => MirrorSimulationStatus.failed,
      };
      notifyListeners();
      return result;
    } catch (_) {
      if (_disposed || generation != _generation) return null;
      _lastSimulation = MirrorSimulationResult.failed(
        horizonDays: _horizonDays,
      );
      _simulationStatus = MirrorSimulationStatus.failed;
      notifyListeners();
      return _lastSimulation;
    }
  }

  /// Organizes freeform typed or spoken habit notes into reviewable drafts
  /// without silently fabricating missing quantities.
  Future<List<MirrorHabitDraft>> organizeHabits({
    required String rawInput,
    required String localeTag,
    MirrorHabitCategory? fallbackCategory,
  }) => habitOrganizer.organize(
    rawInput: rawInput,
    localeTag: localeTag,
    fallbackCategory: fallbackCategory,
  );

  /// Wipes in-memory simulation previews on vault lock, sign-out, or account
  /// switch.
  void clear() {
    if (_disposed) return;
    _generation++;
    _lastSimulation = null;
    _simulationStatus = MirrorSimulationStatus.idle;
    _habitsExpanded = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lastSimulation = null;
    super.dispose();
  }
}
