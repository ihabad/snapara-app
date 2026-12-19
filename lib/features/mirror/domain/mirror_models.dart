import 'dart:typed_data';

import '../../settings/domain/app_preferences.dart';

/// The five lifestyle habit domains tracked in Mirror's expandable Edit Habits
/// panel (Screens 25–27).
enum MirrorHabitCategory {
  nutrition('nutrition'),
  exercise('exercise'),
  dailySteps('daily_steps'),
  waterIntake('water_intake'),
  sleep('sleep');

  const MirrorHabitCategory(this.storageKey);
  final String storageKey;

  static MirrorHabitCategory fromStorageKey(String? raw) =>
      MirrorHabitCategory.values.firstWhere(
        (c) => c.storageKey == raw,
        orElse: () => MirrorHabitCategory.nutrition,
      );
}

/// On-device stylized full-body silhouette presets for Screen 22 (Avatar mode).
enum MirrorAvatarStyle {
  balanced('balanced'),
  athletic('athletic'),
  lean('lean');

  const MirrorAvatarStyle(this.storageKey);
  final String storageKey;
}

/// Interactive comparison modes inside Mirror (Screens 21–23).
enum MirrorCompareMode { split, before, after }

/// Simulation time horizon constants for Screens 21–24.
/// Strictly distinct from AutoMovie video playback duration.
abstract final class MirrorHorizon {
  static const List<int> presetDays = [30, 60, 90, 180, 365];
  static const int defaultDays = 90;
  static const int minCustomDays = 366;
  static const int maxCustomDays = 3650;

  static bool isPreset(int days) => presetDays.contains(days);
}

/// A single habit draft extracted from manual input or voice transcription for
/// Screen 27 (Review AI-Organized Habits).
///
/// [quantityNote] stays strictly nullable when the user did not provide an
/// explicit quantity, target, or duration—Snapara never silently invents values.
final class MirrorHabitDraft {
  const MirrorHabitDraft({
    required this.id,
    required this.category,
    required this.description,
    this.quantityNote,
    this.explicitQuantityFound = false,
  });

  final String id;
  final MirrorHabitCategory category;
  final String description;
  final String? quantityNote;
  final bool explicitQuantityFound;

  /// True when neither [quantityNote] nor an explicit numeric value in
  /// [description] was supplied by the user, flagging Screen 27 to prompt for
  /// optional detail review without fabricating numbers.
  bool get needsDetails {
    final trimmedQty = quantityNote?.trim() ?? '';
    if (trimmedQty.isNotEmpty) return false;
    return !explicitQuantityFound;
  }

  /// Concise vault-safe title saved into encrypted SQLCipher `habit_definitions`.
  String toVaultHabitTitle(String localizedCategoryLabel) {
    final cleanDesc = description.trim();
    final cleanQty = quantityNote?.trim() ?? '';
    if (cleanQty.isEmpty) {
      return '$localizedCategoryLabel: $cleanDesc';
    }
    return '$localizedCategoryLabel: $cleanDesc ($cleanQty)';
  }

  MirrorHabitDraft copyWith({
    MirrorHabitCategory? category,
    String? description,
    String? quantityNote,
    bool clearQuantityNote = false,
    bool? explicitQuantityFound,
  }) => MirrorHabitDraft(
    id: id,
    category: category ?? this.category,
    description: description ?? this.description,
    quantityNote: clearQuantityNote
        ? null
        : (quantityNote ?? this.quantityNote),
    explicitQuantityFound: explicitQuantityFound ?? this.explicitQuantityFound,
  );
}

enum MirrorSimulationOutcomeKind { generated, unavailable, failed }

/// Result of an opt-in AI future transformation preview request.
final class MirrorSimulationResult {
  const MirrorSimulationResult._({
    required this.kind,
    required this.horizonDays,
    this.imageBytes,
    this.isAiGenerated = false,
  });

  const MirrorSimulationResult.generated({
    required Uint8List imageBytes,
    required int horizonDays,
  }) : this._(
         kind: MirrorSimulationOutcomeKind.generated,
         horizonDays: horizonDays,
         imageBytes: imageBytes,
         isAiGenerated: true,
       );

  const MirrorSimulationResult.unavailable({required int horizonDays})
    : this._(
        kind: MirrorSimulationOutcomeKind.unavailable,
        horizonDays: horizonDays,
      );

  const MirrorSimulationResult.failed({required int horizonDays})
    : this._(
        kind: MirrorSimulationOutcomeKind.failed,
        horizonDays: horizonDays,
      );

  final MirrorSimulationOutcomeKind kind;
  final int horizonDays;
  final Uint8List? imageBytes;
  final bool isAiGenerated;
}

/// Typed boundary for opt-in external AI future transformation previews.
/// Callers must verify explicit `externalAiConsentGranted` before invoking.
abstract interface class MirrorSimulationService {
  Future<MirrorSimulationResult> generateSimulation({
    required MirrorExperienceMode experienceMode,
    required int horizonDays,
    required List<String> habitSummaries,
    Uint8List? currentPhotoBytes,
  });
}

/// Honest production default when no remote AI image-simulation endpoint is
/// authorized or connected. Never uploads photos or fabricates outcomes.
final class UnavailableMirrorSimulationService
    implements MirrorSimulationService {
  const UnavailableMirrorSimulationService();

  @override
  Future<MirrorSimulationResult> generateSimulation({
    required MirrorExperienceMode experienceMode,
    required int horizonDays,
    required List<String> habitSummaries,
    Uint8List? currentPhotoBytes,
  }) async => MirrorSimulationResult.unavailable(horizonDays: horizonDays);
}

enum VoiceTranscriptOutcomeKind {
  transcribed,
  unavailable,
  denied,
  canceled,
  failed,
}

final class VoiceTranscriptResult {
  const VoiceTranscriptResult._({required this.kind, this.transcript = ''});

  const VoiceTranscriptResult.transcribed(String transcript)
    : this._(kind: VoiceTranscriptOutcomeKind.transcribed, transcript: transcript);

  const VoiceTranscriptResult.unavailable()
    : this._(kind: VoiceTranscriptOutcomeKind.unavailable);

  const VoiceTranscriptResult.denied()
    : this._(kind: VoiceTranscriptOutcomeKind.denied);

  const VoiceTranscriptResult.canceled()
    : this._(kind: VoiceTranscriptOutcomeKind.canceled);

  const VoiceTranscriptResult.failed()
    : this._(kind: VoiceTranscriptOutcomeKind.failed);

  final VoiceTranscriptOutcomeKind kind;
  final String transcript;
}

/// Typed boundary for Press & Hold voice habit transcription across the 10
/// supported LTR languages.
abstract interface class HabitVoiceTranscriber {
  Future<VoiceTranscriptResult> transcribe({required String localeTag});
}

/// Honest production default when no on-device or authorized speech engine is
/// connected. Never silently records or uploads audio; users can type or paste
/// directly into the editable transcription preview.
final class UnavailableHabitVoiceTranscriber implements HabitVoiceTranscriber {
  const UnavailableHabitVoiceTranscriber();

  @override
  Future<VoiceTranscriptResult> transcribe({required String localeTag}) async =>
      const VoiceTranscriptResult.unavailable();
}

/// Typed boundary for organizing freeform typed/spoken habit text into
/// structured per-category drafts for Screen 27 review.
abstract interface class HabitAiOrganizer {
  Future<List<MirrorHabitDraft>> organize({
    required String rawInput,
    required String localeTag,
    MirrorHabitCategory? fallbackCategory,
  });
}

/// Deterministic, fully on-device habit organizer supporting all 10 LTR
/// languages. Extracts explicit numeric quantities only when literally present
/// in user text and flags items lacking quantities/details for manual review—
/// never silently inventing quantities or habits.
final class LocalHabitDraftOrganizer implements HabitAiOrganizer {
  const LocalHabitDraftOrganizer();

  static final RegExp _splitPattern = RegExp(
    r'[\n,;•·،、，]+|\s+(?:and|und|et|dan|và|y|e|และ|और)\s+',
    caseSensitive: false,
  );

  static final RegExp _quantityPattern = RegExp(
    r'(\d+(?:[.,]\d+)?\s*(?:ml|l|liters?|litres?|oz|cups?|glasses?|steps?|pasos?|schritte|pas|langkah|bước|ก้าว|कदम|步|min(?:utes?|s)?|hrs?|hours?|h|km|mi|kcal|cal(?:ories?)?|g|grams?|kg|lb|x|times?|days?/wk|สัปดาห์|ชั่วโมง|นาที|ลิตร|แก้ว|小时|分钟|升|杯|घंटे|मिनट|लीटर)?)',
    caseSensitive: false,
  );

  static const Map<MirrorHabitCategory, List<String>> _keywords = {
    MirrorHabitCategory.waterIntake: [
      'water',
      'hydrat',
      'drink',
      'agua',
      'água',
      'wasser',
      'eau',
      'air',
      'minum',
      'nước',
      'uống',
      'น้ำ',
      'ดื่ม',
      'पानी',
      '水',
      '喝水',
      'liter',
      'litre',
      'ml',
    ],
    MirrorHabitCategory.sleep: [
      'sleep',
      'bed',
      'nap',
      'rest',
      'dormir',
      'sueño',
      'sono',
      'schlaf',
      'sommeil',
      'tidur',
      'ngủ',
      'นอน',
      'नींद',
      'सोना',
      '睡',
      '睡眠',
    ],
    MirrorHabitCategory.dailySteps: [
      'step',
      'walk',
      'paso',
      'caminar',
      'passo',
      'caminhar',
      'schritt',
      'gehen',
      'marche',
      'pas ',
      'langkah',
      'jalan',
      'bước',
      'đi bộ',
      'ก้าว',
      'เดิน',
      'कदम',
      'चलना',
      '步',
      '步行',
    ],
    MirrorHabitCategory.exercise: [
      'workout',
      'exercise',
      'gym',
      'run',
      'lift',
      'train',
      'cardio',
      'yoga',
      'swim',
      'cycl',
      'strength',
      'stretch',
      'ejercicio',
      'entren',
      'correr',
      'treino',
      'exercício',
      'sport',
      'laufen',
      'entraînement',
      'exercice',
      'olahraga',
      'lari',
      'tập',
      'chạy',
      'ออกกำลัง',
      'วิ่ง',
      'व्यायाम',
      'कसरत',
      '运动',
      '锻炼',
      '跑步',
    ],
    MirrorHabitCategory.nutrition: [
      'eat',
      'meal',
      'food',
      'protein',
      'salad',
      'veggie',
      'vegetable',
      'fruit',
      'breakfast',
      'lunch',
      'dinner',
      'snack',
      'sugar',
      'carb',
      'calorie',
      'diet',
      'comida',
      'proteína',
      'verdura',
      'refeição',
      'essen',
      'ernährung',
      'repas',
      'manger',
      'makan',
      'sayur',
      'ăn',
      'đạm',
      'อาหาร',
      'กิน',
      'प्रोटीन',
      'खाना',
      'भोजन',
      '饮食',
      '蛋白',
      '蔬菜',
      '吃',
    ],
  };

  @override
  Future<List<MirrorHabitDraft>> organize({
    required String rawInput,
    required String localeTag,
    MirrorHabitCategory? fallbackCategory,
  }) async {
    final cleaned = rawInput.trim();
    if (cleaned.isEmpty) return const [];

    final segments = cleaned
        .split(_splitPattern)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    final results = <MirrorHabitDraft>[];
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      final category =
          _detectCategory(segment) ??
          fallbackCategory ??
          MirrorHabitCategory.nutrition;
      final match = _quantityPattern.firstMatch(segment);
      final extractedQty = match?.group(1)?.trim();
      final hasExplicitNumber = extractedQty != null && extractedQty.isNotEmpty;
      results.add(
        MirrorHabitDraft(
          id: 'draft-$i-${segment.hashCode}',
          category: category,
          description: segment,
          quantityNote: hasExplicitNumber ? extractedQty : null,
          explicitQuantityFound: hasExplicitNumber,
        ),
      );
    }
    return results;
  }

  MirrorHabitCategory? _detectCategory(String text) {
    final lower = text.toLowerCase();
    for (final entry in _keywords.entries) {
      for (final kw in entry.value) {
        if (lower.contains(kw)) return entry.key;
      }
    }
    return null;
  }
}
