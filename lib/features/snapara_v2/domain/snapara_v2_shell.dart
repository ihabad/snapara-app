import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Confirmed Snapara 2.0 5-tab navigation shell.
enum SnaparaV2Tab {
  mirror,
  capture,
  chapters,
  intelligence,
  me;

  String label(AppLocalizations s) => switch (this) {
    SnaparaV2Tab.mirror => s.v2TabMirror,
    SnaparaV2Tab.capture => s.v2TabCapture,
    SnaparaV2Tab.chapters => s.v2TabChapters,
    SnaparaV2Tab.intelligence => s.v2TabIntelligence,
    SnaparaV2Tab.me => s.v2TabMe,
  };

  IconData get icon => switch (this) {
    SnaparaV2Tab.mirror => Icons.auto_awesome_outlined,
    SnaparaV2Tab.capture => Icons.camera_alt_outlined,
    SnaparaV2Tab.chapters => Icons.collections_bookmark_outlined,
    SnaparaV2Tab.intelligence => Icons.insights_outlined,
    SnaparaV2Tab.me => Icons.person_outline,
  };
}

/// Route paths for Snapara 2.0 Parts 01–17 (Screens 01–67 + Closing Panel).
abstract final class SnaparaV2Routes {
  static const String splash = '/v2/splash';
  static const String welcome = '/v2/welcome';
  static const String demoTour = '/v2/demo-tour';
  static const String createAccount = '/v2/create-account';
  static const String emailVerification = '/v2/verify-email';
  static const String personalization = '/v2/personalization';
  static const String privacyIntro = '/v2/privacy-intro';
  static const String magicImport = '/v2/magic-import';
  static const String importReview = '/v2/import-review';
  static const String connectHealth = '/v2/connect-health';
  static const String healthDetail = '/v2/health-detail';
  static const String baselineSetup = '/v2/baseline-setup';
  static const String emptyMirror = '/v2/empty-mirror';
  static const String cameraPermission = '/v2/camera-permission';
  static const String smartCapture = '/v2/smart-capture';
  static const String capturePreviewProofSeal = '/v2/capture-preview';
  static const String mirrorHome = '/v2/mirror-home';
  static const String compareDatePicker = '/v2/compare-picker';
  static const String compareNoiseFloor = '/v2/compare-noise-floor';
  static const String photoDetail = '/v2/photo-detail';
  static const String timelineArchive = '/v2/timeline-archive';
  static const String captureHistory = '/v2/capture-history';
  static const String archiveSearch = '/v2/archive-search';
  static const String photoMetadataEdit = '/v2/photo-metadata-edit';
  static const String chaptersHome = '/v2/chapters-home';
  static const String chapterTemplates = '/v2/chapter-templates';
  static const String createCustomChapter = '/v2/create-chapter';
  static const String activeChapterDetail = '/v2/active-chapter';
  static const String chapterReview = '/v2/chapter-review';
  static const String weeklyReflection = '/v2/weekly-reflection';
  static const String milestones = '/v2/milestones';
  static const String chapterPauseExtend = '/v2/chapter-pause-extend';
  static const String intelligenceHome = '/v2/intelligence-home';
  static const String voiceIntelligence = '/v2/voice-intelligence';
  static const String evidenceAnswer = '/v2/evidence-answer';
  static const String insufficientEvidence = '/v2/insufficient-evidence';
  static const String reportBuilder = '/v2/report-builder';
  static const String reportDetail = '/v2/report-detail';
  static const String reportExportPreview = '/v2/report-export';
  static const String professionalSharing = '/v2/professional-sharing';
  static const String createTransformationFilm = '/v2/create-film';
  static const String filmStyleMusic = '/v2/film-style-music';
  static const String filmPreviewExport = '/v2/film-preview-export';
  static const String filmLibrary = '/v2/film-library';
  static const String fitnessDashboard = '/v2/fitness-dashboard';
  static const String manualEntry = '/v2/manual-entry';
  static const String wearableConnection = '/v2/wearable-connection';
  static const String offlineSync = '/v2/offline-sync';
  static const String meVault = '/v2/me-vault';
  static const String profileEdit = '/v2/profile-edit';
  static const String subscription = '/v2/subscription';
  static const String manageSubscription = '/v2/manage-subscription';
  static const String privacySettings = '/v2/privacy-settings';
  static const String sharedReports = '/v2/shared-reports';
  static const String notifications = '/v2/notifications';
  static const String helpSupport = '/v2/help-support';
  static const String exportDelete = '/v2/export-delete';
  static const String deleteAccountConfirm = '/v2/delete-account-confirm';
  static const String loginRecovery = '/v2/login-recovery';
  static const String resetPassword = '/v2/reset-password';
  static const String unitsLanguage = '/v2/units-language';
  static const String storageManagement = '/v2/storage-management';
  static const String accessibilitySettings = '/v2/accessibility-settings';
  static const String appearanceSettings = '/v2/appearance-settings';
  static const String aboutLegal = '/v2/about-legal';
  static const String privacyPolicy = '/v2/privacy-policy';
  static const String termsOfService = '/v2/terms-of-service';
  static const String closingArchitecture = '/v2/closing-architecture';

  static const Set<String> publicEntryRoutes = {
    splash,
    welcome,
    demoTour,
    createAccount,
    loginRecovery,
    resetPassword,
  };
}
