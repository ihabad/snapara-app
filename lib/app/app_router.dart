import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/snapara_components.dart';
import '../core/widgets/snapara_media.dart';
import '../core/widgets/snapara_scaffold.dart';
import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/auth_pages.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/authentication/presentation/local_authentication_page.dart';
import '../features/billing/presentation/billing_controller.dart';
import '../features/billing/presentation/billing_records_pages.dart';
import '../features/billing/presentation/credits_wallet_page.dart';
import '../features/billing/presentation/plan_billing_page.dart';
import '../features/capture/domain/capture_media.dart';
import '../features/capture/domain/food_scanner.dart';
import '../features/capture/presentation/food_scanner_page.dart';
import '../features/capture/presentation/manual_food_log_page.dart';
import '../features/capture/presentation/production_archive_page.dart';
import '../features/capture/presentation/production_camera_page.dart';
import '../features/capture/presentation/production_capture_controller.dart';
import '../features/capture/presentation/production_compare_page.dart';
import '../features/capture/presentation/production_import_page.dart';
import '../features/health/presentation/health_permissions_page.dart';
import '../features/health/presentation/health_sync_controller.dart';
import '../features/health/presentation/health_sync_page.dart';
import '../features/journeys/domain/journey.dart';
import '../features/journeys/presentation/journey_controller.dart';
import '../features/lifestyle/presentation/lifestyle_controller.dart';
import '../features/mirror/presentation/mirror_controller.dart';
import '../features/onboarding/presentation/camera_privacy_consent_page.dart';
import '../features/onboarding/presentation/choose_experience_page.dart';
import '../features/onboarding/presentation/personal_details_page.dart';
import '../features/premium_showcase/data/snapara_showcase_adapters.dart';
import '../features/premium_showcase/presentation/snapara_onboarding_consent_screen.dart';
import '../features/premium_showcase/presentation/snapara_paywall_screen.dart';
import '../features/premium_showcase/presentation/snapara_showcase_controller.dart';
import '../features/premium_showcase/presentation/snapara_showcase_shell.dart';
import '../features/premium_showcase/presentation/snapara_state_views.dart';
import '../features/private_storage/data/android_private_vault.dart';
import '../features/progress/presentation/progress_controller.dart';
import '../features/reports/presentation/monthly_recap_page.dart';
import '../features/reports/presentation/reports_controller.dart';
import '../features/reports/presentation/storage_backup_page.dart';
import '../features/reports/presentation/studio_movie_page.dart';
import '../features/reports/presentation/vault_backup_controller.dart';
import '../features/settings/presentation/appearance_settings_page.dart';
import '../features/settings/presentation/language_selection_page.dart';
import '../features/settings/presentation/measurement_units_page.dart';
import '../features/settings/presentation/notifications_page.dart';
import '../features/settings/presentation/preferences_controller.dart';
import '../features/snapara_v2/domain/snapara_v2_shell.dart';
import '../features/snapara_v2/presentation/v2_active_chapter_detail_screen.dart';
import '../features/snapara_v2/presentation/v2_age_account_creation_screen.dart';
import '../features/snapara_v2/presentation/v2_archive_search_screen.dart';
import '../features/snapara_v2/presentation/v2_baseline_setup_screen.dart';
import '../features/snapara_v2/presentation/v2_camera_permission_screen.dart';
import '../features/snapara_v2/presentation/v2_capture_history_screen.dart';
import '../features/snapara_v2/presentation/v2_capture_preview_proof_seal_screen.dart';
import '../features/snapara_v2/presentation/v2_chapter_pause_extend_screen.dart';
import '../features/snapara_v2/presentation/v2_chapter_review_screen.dart';
import '../features/snapara_v2/presentation/v2_chapter_templates_screen.dart';
import '../features/snapara_v2/presentation/v2_chapters_home_screen.dart';
import '../features/snapara_v2/presentation/v2_compare_date_picker_screen.dart';
import '../features/snapara_v2/presentation/v2_compare_noise_floor_screen.dart';
import '../features/snapara_v2/presentation/v2_connect_health_screen.dart';
import '../features/snapara_v2/presentation/v2_create_custom_chapter_screen.dart';
import '../features/snapara_v2/presentation/v2_create_transformation_film_screen.dart';
import '../features/snapara_v2/presentation/v2_delete_account_confirmation_screen.dart';
import '../features/snapara_v2/presentation/v2_demo_archive_tour_screen.dart';
import '../features/snapara_v2/presentation/v2_email_verification_screen.dart';
import '../features/snapara_v2/presentation/v2_empty_mirror_screen.dart';
import '../features/snapara_v2/presentation/v2_evidence_answer_screen.dart';
import '../features/snapara_v2/presentation/v2_export_delete_screen.dart';
import '../features/snapara_v2/presentation/v2_film_library_screen.dart';
import '../features/snapara_v2/presentation/v2_film_preview_export_screen.dart';
import '../features/snapara_v2/presentation/v2_film_style_music_screen.dart';
import '../features/snapara_v2/presentation/v2_fitness_dashboard_screen.dart';
import '../features/snapara_v2/presentation/v2_health_connection_detail_screen.dart';
import '../features/snapara_v2/presentation/v2_help_support_screen.dart';
import '../features/snapara_v2/presentation/v2_import_review_screen.dart';
import '../features/snapara_v2/presentation/v2_insufficient_evidence_screen.dart';
import '../features/snapara_v2/presentation/v2_intelligence_home_screen.dart';
import '../features/snapara_v2/presentation/v2_intelligence_report_builder_screen.dart';
import '../features/snapara_v2/presentation/v2_login_recovery_screen.dart';
import '../features/snapara_v2/presentation/v2_magic_import_screen.dart';
import '../features/snapara_v2/presentation/v2_manage_subscription_screen.dart';
import '../features/snapara_v2/presentation/v2_manual_entry_screen.dart';
import '../features/snapara_v2/presentation/v2_me_vault_screen.dart';
import '../features/snapara_v2/presentation/v2_milestones_screen.dart';
import '../features/snapara_v2/presentation/v2_mirror_home_screen.dart';
import '../features/snapara_v2/presentation/v2_notifications_screen.dart';
import '../features/snapara_v2/presentation/v2_offline_sync_screen.dart';
import '../features/snapara_v2/presentation/v2_personalization_screen.dart';
import '../features/snapara_v2/presentation/v2_photo_detail_screen.dart';
import '../features/snapara_v2/presentation/v2_photo_metadata_edit_screen.dart';
import '../features/snapara_v2/presentation/v2_privacy_introduction_screen.dart';
import '../features/snapara_v2/presentation/v2_privacy_settings_screen.dart';
import '../features/snapara_v2/presentation/v2_professional_sharing_screen.dart';
import '../features/snapara_v2/presentation/v2_profile_edit_screen.dart';
import '../features/snapara_v2/presentation/v2_report_detail_screen.dart';
import '../features/snapara_v2/presentation/v2_report_export_preview_screen.dart';
import '../features/snapara_v2/presentation/v2_reset_password_screen.dart';
import '../features/snapara_v2/presentation/v2_units_language_screen.dart';
import '../features/snapara_v2/presentation/v2_storage_management_screen.dart';
import '../features/snapara_v2/presentation/v2_accessibility_settings_screen.dart';
import '../features/snapara_v2/presentation/v2_appearance_settings_screen.dart';
import '../features/snapara_v2/presentation/v2_about_legal_screen.dart';
import '../features/snapara_v2/presentation/v2_privacy_policy_screen.dart';
import '../features/snapara_v2/presentation/v2_terms_of_service_screen.dart';
import '../features/snapara_v2/presentation/v2_closing_architecture_panel.dart';
import '../features/snapara_v2/presentation/v2_shared_reports_screen.dart';
import '../features/snapara_v2/presentation/v2_smart_capture_screen.dart';
import '../features/snapara_v2/presentation/v2_splash_screen.dart';
import '../features/snapara_v2/presentation/v2_subscription_screen.dart';
import '../features/snapara_v2/presentation/v2_timeline_archive_screen.dart';
import '../features/snapara_v2/presentation/v2_voice_intelligence_screen.dart';
import '../features/snapara_v2/presentation/v2_wearable_connection_screen.dart';
import '../features/snapara_v2/presentation/v2_weekly_reflection_screen.dart';
import '../features/snapara_v2/presentation/v2_welcome_screen.dart';
import '../features/timeline/presentation/today_controller.dart';
import '../features/videos/presentation/create_transformation_video_page.dart';
import '../features/videos/presentation/transformation_video_controller.dart';
import '../features/videos/presentation/transformation_video_library_page.dart';
import '../features/videos/presentation/transformation_video_playback_page.dart';
import '../features/workspace/domain/workspace_section.dart';
import '../features/workspace/presentation/about_support_page.dart';
import '../features/workspace/presentation/account_security_page.dart';
import '../features/workspace/presentation/delete_account_page.dart';
import '../features/workspace/presentation/legal_document_page.dart';
import '../features/workspace/presentation/profile_page.dart';
import '../features/workspace/presentation/workspace_controller.dart';
import '../features/workspace/presentation/workspace_shell_page.dart';
import '../l10n/generated/app_localizations.dart';

GoRouter createAppRouter({
  required AuthenticationController authentication,
  required AccountBoundaryController accountBoundary,
  BillingController? billing,
  required PreferencesController preferences,
  required WorkspaceController workspace,
  JourneyController? journeys,
  TodayController? today,
  LifestyleController? lifestyle,
  ProgressController? progress,
  MirrorController? mirror,
  HealthSyncController? healthSync,
  TransformationVideoController? videos,
  ProductionCaptureController? capture,
  DeviceCaptureDriver? captureDriver,
  FoodScanEstimator foodEstimator = const UnavailableFoodScanEstimator(),
  ReportsController? reports,
  VaultBackupController? backup,
  VoidCallback? onSyncDomainData,
  VoidCallback? onVaultErased,
  Listenable? extraRefresh,
  bool Function()? allowsOfflineAccess,
  Future<bool> Function()? checkDeviceLockAvailable,
  VoidCallback? onVerifyOnline,
  bool enableShowcaseConsentGate = false,
  bool emulatorPreview = false,
}) {
  if (emulatorPreview) {
    const entry = '/';
    const verified = '/verified-preview';
    return GoRouter(
      refreshListenable: authentication,
      redirect: (context, state) {
        final destination = authentication.stage == AuthenticationStage.verified
            ? verified
            : entry;
        return state.matchedLocation == destination ? null : destination;
      },
      routes: [
        GoRoute(
          path: entry,
          builder: (context, state) =>
              LocalAuthenticationPage(controller: authentication),
        ),
        GoRoute(
          path: verified,
          builder: (context, state) =>
              LocalVerifiedPage(controller: authentication),
        ),
      ],
    );
  }

  const splashRoute = '/splash';
  const welcomeRoute = '/welcome';
  const languageRoute = '/language';
  const verifyRoute = '/verify-email';
  const publicRoutes = {
    welcomeRoute,
    languageRoute,
    '/sign-in',
    '/register',
    '/forgot-password',
    '/reset-password',
    '/reset-password-verify',
    '/reset-password-new',
    ...SnaparaV2Routes.publicEntryRoutes,
  };

  return GoRouter(
    initialLocation: splashRoute,
    refreshListenable: Listenable.merge([
      authentication,
      accountBoundary,
      workspace,
      if (enableShowcaseConsentGate) preferences,
      ?extraRefresh,
    ]),
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (authentication.stage == AuthenticationStage.checking) {
        return location == splashRoute ? null : splashRoute;
      }
      if (authentication.stage == AuthenticationStage.signedOut) {
        final returnRoute = authentication.pendingSignedOutRoute;
        if (returnRoute != null && publicRoutes.contains(returnRoute)) {
          if (location == returnRoute) {
            authentication.consumePendingSignedOutRoute();
            return null;
          }
          return returnRoute;
        }
        return publicRoutes.contains(location) ? null : welcomeRoute;
      }
      final hasVerifiedSession =
          authentication.stage == AuthenticationStage.verified ||
          (authentication.stage == AuthenticationStage.unavailable &&
              (allowsOfflineAccess?.call() ?? false));
      if (authentication.stage == AuthenticationStage.verified &&
          accountBoundary.stage == AccountBoundaryStage.loading) {
        return location == splashRoute ? null : splashRoute;
      }
      if (!hasVerifiedSession || !accountBoundary.allowsProductAccess) {
        return location == verifyRoute ? null : verifyRoute;
      }
      if (location == '/' ||
          location == splashRoute ||
          location == verifyRoute ||
          (publicRoutes.contains(location) && location != languageRoute)) {
        return SnaparaTab.home.path;
      }
      if (enableShowcaseConsentGate &&
          location == '/showcase' &&
          !preferences.cameraPrivacyAcknowledged) {
        return '/showcase/consent';
      }
      if ((location.startsWith('/capture') ||
              location.startsWith('/journey/videos') ||
              location.startsWith('/reports') ||
              location.startsWith('/onboarding') ||
              location == '/profile' ||
              location.startsWith('/profile/')) &&
          (workspace.stage == WorkspaceStage.vaultLocked ||
              workspace.stage == WorkspaceStage.offlineExpired)) {
        return SnaparaTab.home.path;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: splashRoute,
        builder: (context, state) => const AuthSplashPage(),
      ),
      GoRoute(
        path: welcomeRoute,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: SnaparaV2Routes.splash,
        builder: (context, state) =>
            const V2SplashScreen(showContinueAction: true),
      ),
      GoRoute(
        path: SnaparaV2Routes.welcome,
        builder: (context, state) => const V2WelcomeScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.demoTour,
        builder: (context, state) => const V2DemoArchiveTourScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.createAccount,
        builder: (context, state) =>
            V2AgeAccountCreationScreen(controller: authentication),
      ),
      GoRoute(
        path: SnaparaV2Routes.emailVerification,
        builder: (context, state) =>
            V2EmailVerificationScreen(controller: authentication),
      ),
      GoRoute(
        path: SnaparaV2Routes.personalization,
        builder: (context, state) => const V2PersonalizationScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.privacyIntro,
        builder: (context, state) => const V2PrivacyIntroductionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.magicImport,
        builder: (context, state) => const V2MagicImportScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.importReview,
        builder: (context, state) => const V2ImportReviewScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.connectHealth,
        builder: (context, state) => const V2ConnectHealthScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.healthDetail,
        builder: (context, state) => const V2HealthConnectionDetailScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.baselineSetup,
        builder: (context, state) => const V2BaselineSetupScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.emptyMirror,
        builder: (context, state) => const V2EmptyMirrorScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.cameraPermission,
        builder: (context, state) => const V2CameraPermissionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.smartCapture,
        builder: (context, state) => const V2SmartCaptureScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.capturePreviewProofSeal,
        builder: (context, state) => const V2CapturePreviewProofSealScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.mirrorHome,
        builder: (context, state) => const V2MirrorHomeScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.compareDatePicker,
        builder: (context, state) => const V2CompareDatePickerScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.compareNoiseFloor,
        builder: (context, state) => const V2CompareNoiseFloorScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.photoDetail,
        builder: (context, state) => const V2PhotoDetailScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.timelineArchive,
        builder: (context, state) => const V2TimelineArchiveScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.captureHistory,
        builder: (context, state) => const V2CaptureHistoryScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.archiveSearch,
        builder: (context, state) => const V2ArchiveSearchScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.photoMetadataEdit,
        builder: (context, state) => const V2PhotoMetadataEditScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.chaptersHome,
        builder: (context, state) => const V2ChaptersHomeScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.chapterTemplates,
        builder: (context, state) => const V2ChapterTemplatesScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.createCustomChapter,
        builder: (context, state) => const V2CreateCustomChapterScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.activeChapterDetail,
        builder: (context, state) => const V2ActiveChapterDetailScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.chapterReview,
        builder: (context, state) => const V2ChapterReviewScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.weeklyReflection,
        builder: (context, state) => const V2WeeklyReflectionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.milestones,
        builder: (context, state) => const V2MilestonesScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.chapterPauseExtend,
        builder: (context, state) => const V2ChapterPauseExtendScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.intelligenceHome,
        builder: (context, state) => const V2IntelligenceHomeScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.voiceIntelligence,
        builder: (context, state) => const V2VoiceIntelligenceScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.evidenceAnswer,
        builder: (context, state) => const V2EvidenceAnswerScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.insufficientEvidence,
        builder: (context, state) => const V2InsufficientEvidenceScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.reportBuilder,
        builder: (context, state) => const V2IntelligenceReportBuilderScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.reportDetail,
        builder: (context, state) => const V2ReportDetailScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.reportExportPreview,
        builder: (context, state) => const V2ReportExportPreviewScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.professionalSharing,
        builder: (context, state) => const V2ProfessionalSharingScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.createTransformationFilm,
        builder: (context, state) => const V2CreateTransformationFilmScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.filmStyleMusic,
        builder: (context, state) => const V2FilmStyleMusicScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.filmPreviewExport,
        builder: (context, state) => const V2FilmPreviewExportScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.filmLibrary,
        builder: (context, state) => const V2FilmLibraryScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.fitnessDashboard,
        builder: (context, state) => const V2FitnessDashboardScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.manualEntry,
        builder: (context, state) => const V2ManualEntryScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.wearableConnection,
        builder: (context, state) => const V2WearableConnectionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.offlineSync,
        builder: (context, state) => const V2OfflineSyncScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.meVault,
        builder: (context, state) => const V2MeVaultScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.profileEdit,
        builder: (context, state) => const V2ProfileEditScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.subscription,
        builder: (context, state) => const V2SubscriptionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.manageSubscription,
        builder: (context, state) => const V2ManageSubscriptionScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.privacySettings,
        builder: (context, state) => const V2PrivacySettingsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.sharedReports,
        builder: (context, state) => const V2SharedReportsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.notifications,
        builder: (context, state) => const V2NotificationsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.helpSupport,
        builder: (context, state) => const V2HelpSupportScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.exportDelete,
        builder: (context, state) => const V2ExportDeleteScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.deleteAccountConfirm,
        builder: (context, state) => const V2DeleteAccountConfirmationScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.loginRecovery,
        builder: (context, state) =>
            V2LoginRecoveryScreen(controller: authentication),
      ),
      GoRoute(
        path: SnaparaV2Routes.resetPassword,
        builder: (context, state) => const V2ResetPasswordScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.unitsLanguage,
        builder: (context, state) => const V2UnitsLanguageScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.storageManagement,
        builder: (context, state) => const V2StorageManagementScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.accessibilitySettings,
        builder: (context, state) => const V2AccessibilitySettingsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.appearanceSettings,
        builder: (context, state) => const V2AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.aboutLegal,
        builder: (context, state) => const V2AboutLegalScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.privacyPolicy,
        builder: (context, state) => const V2PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.termsOfService,
        builder: (context, state) => const V2TermsOfServiceScreen(),
      ),
      GoRoute(
        path: SnaparaV2Routes.closingArchitecture,
        builder: (context, state) => const V2ClosingArchitecturePanel(),
      ),
      GoRoute(
        path: languageRoute,
        builder: (context, state) =>
            LanguageSelectionPage(preferences: preferences),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => LoginPage(controller: authentication),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) =>
            CreateAccountPage(controller: authentication),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) =>
            ForgotPasswordPage(controller: authentication),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) =>
            ForgotPasswordPage(controller: authentication),
      ),
      GoRoute(
        path: '/reset-password-verify',
        builder: (context, state) =>
            PasswordResetVerifyPage(controller: authentication),
      ),
      GoRoute(
        path: '/reset-password-new',
        builder: (context, state) =>
            NewPasswordPage(controller: authentication),
      ),
      GoRoute(
        path: verifyRoute,
        builder: (context, state) => VerifyAndStatusPage(
          auth: authentication,
          accountBoundary: accountBoundary,
        ),
      ),
      GoRoute(
        path: '/today',
        redirect: (context, state) => SnaparaTab.home.path,
      ),
      GoRoute(
        path: '/progress',
        redirect: (context, state) => SnaparaTab.mirror.path,
      ),
      GoRoute(
        path: '/lifestyle',
        redirect: (context, state) => SnaparaTab.journey.path,
      ),
      GoRoute(
        path: '/onboarding/profile',
        builder: (context, state) => PersonalDetailsPage(
          preferences: preferences,
          journeys: journeys,
          progress: progress,
          reports: reports,
          onSyncDomainData: onSyncDomainData,
        ),
      ),
      GoRoute(
        path: '/onboarding/experience',
        builder: (context, state) =>
            ChooseExperiencePage(preferences: preferences),
      ),
      GoRoute(
        path: '/onboarding/camera-consent',
        builder: (context, state) => CameraPrivacyConsentPage(
          preferences: preferences,
          returnToPrevious: state.uri.queryParameters['return'] == '1',
        ),
      ),
      for (final tab in SnaparaTab.values)
        GoRoute(
          path: tab.path,
          builder: (context, state) => WorkspaceShellPage(
            currentTab: tab,
            workspace: workspace,
            preferences: preferences,
            accountBoundary: accountBoundary,
            auth: authentication,
            backup: backup,
            journeys: journeys,
            today: today,
            lifestyle: lifestyle,
            progress: progress,
            mirror: mirror,
            healthSync: healthSync,
            capture: capture,
            reports: reports,
            onSyncDomainData: onSyncDomainData,
            onVerifyOnline: onVerifyOnline,
          ),
        ),
      GoRoute(
        path: '/capture/camera',
        builder: (context, state) {
          final modeParam = state.uri.queryParameters['mode'];
          final mode = SmartCameraMode.values.firstWhere(
            (m) => m.name == modeParam,
            orElse: () => SmartCameraMode.fullBody,
          );
          final poseParam = state.uri.queryParameters['pose'];
          final initialPose = CapturePose.values.firstWhere(
            (p) => p.name == poseParam,
            orElse: () => CapturePose.front,
          );
          final rawTimer = int.tryParse(
            state.uri.queryParameters['timer'] ?? '',
          );
          final initialTimer = const [0, 3, 5, 10].contains(rawTimer)
              ? rawTimer!
              : (mode == SmartCameraMode.handsFree ? 5 : 0);
          final facingParam = state.uri.queryParameters['facing'];
          final initialFacing = facingParam == CameraFacing.front.name
              ? CameraFacing.front
              : (facingParam == CameraFacing.rear.name
                    ? CameraFacing.rear
                    : (mode == SmartCameraMode.mirrorSelfie
                          ? CameraFacing.front
                          : CameraFacing.rear));
          return _guardedCaptureRoute(
            context,
            workspace: workspace,
            journeys: journeys,
            capture: capture,
            onVerifyOnline: onVerifyOnline,
            readyBuilder: (journey) => captureDriver == null
                ? _captureUnavailableFallback(context)
                : ProductionCameraPage(
                    driver: captureDriver,
                    capture: capture!,
                    journeyId: journey.id,
                    mode: mode,
                    initialPose: initialPose,
                    initialTimer: initialTimer,
                    initialFacing: initialFacing,
                    onPhotoSaved: onSyncDomainData ?? () {},
                  ),
          );
        },
      ),
      GoRoute(
        path: '/capture/food-scanner',
        builder: (context, state) => _guardedFoodRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          lifestyle: lifestyle,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => FoodScannerPage(
            preferences: preferences,
            lifestyle: lifestyle!,
            journeyId: journey.id,
            estimator: foodEstimator,
            driver: captureDriver,
            onMealSaved: onSyncDomainData ?? () {},
          ),
        ),
      ),
      GoRoute(
        path: '/capture/food-log',
        builder: (context, state) => _guardedFoodRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          lifestyle: lifestyle,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => ManualFoodLogPage(
            lifestyle: lifestyle!,
            journeyId: journey.id,
            onMealSaved: onSyncDomainData ?? () {},
          ),
        ),
      ),
      GoRoute(
        path: '/capture/import',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => ProductionImportPage(
            capture: capture!,
            journeyId: journey.id,
            onPhotosImported: onSyncDomainData ?? () {},
          ),
        ),
      ),
      GoRoute(
        path: '/capture/archive',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => ProductionArchivePage(
            capture: capture!,
            journeyId: journey.id,
            onArchiveChanged: onSyncDomainData ?? () {},
            initialTrash: state.uri.queryParameters['trash'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/capture/compare',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => ProductionComparePage(
            capture: capture!,
            journeyId: journey.id,
            journeyStartDate: journey.startedAt,
          ),
        ),
      ),
      GoRoute(
        path: '/journey/videos',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => (videos == null || reports == null)
              ? _captureUnavailableFallback(context)
              : TransformationVideoLibraryPage(
                  videos: videos,
                  reports: reports,
                  capture: capture!,
                ),
        ),
      ),
      GoRoute(
        path: '/journey/videos/create',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => (videos == null || reports == null)
              ? _captureUnavailableFallback(context)
              : CreateTransformationVideoPage(
                  videos: videos,
                  reports: reports,
                  capture: capture!,
                  journey: journey,
                  uid: authentication.uid ?? authentication.cachedUid ?? '',
                  isPro: accountBoundary.summary?.plan.isPaid ?? false,
                  onArchiveChanged: onSyncDomainData ?? () {},
                ),
        ),
      ),
      GoRoute(
        path: '/journey/videos/:id/play',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => (videos == null || reports == null)
              ? _captureUnavailableFallback(context)
              : TransformationVideoPlaybackPage(
                  videoId: state.pathParameters['id'] ?? '',
                  videos: videos,
                  reports: reports,
                  capture: capture!,
                ),
        ),
      ),
      GoRoute(
        path: '/reports/studio',
        builder: (context, state) => _guardedCaptureRoute(
          context,
          workspace: workspace,
          journeys: journeys,
          capture: capture,
          onVerifyOnline: onVerifyOnline,
          readyBuilder: (journey) => reports == null
              ? _captureUnavailableFallback(context)
              : ProductionStudioMoviePage(
                  reports: reports,
                  capture: capture!,
                  preferences: preferences,
                  isPro: accountBoundary.summary?.plan.isPaid ?? false,
                ),
        ),
      ),
      GoRoute(
        path: '/reports/monthly-recap',
        builder: (context, state) => ListenableBuilder(
          listenable: workspace,
          builder: (context, _) {
            if (workspace.stage != WorkspaceStage.ready ||
                journeys == null ||
                capture == null ||
                reports == null) {
              return WorkspaceShellPage(
                currentTab: SnaparaTab.reports,
                workspace: workspace,
                auth: authentication,
                backup: backup,
                onVerifyOnline: onVerifyOnline,
              );
            }
            return MonthlyRecapPage(
              journeys: journeys,
              capture: capture,
              reports: reports,
              preferences: preferences,
              isPro: accountBoundary.summary?.plan.isPaid ?? false,
            );
          },
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => ProfilePage(
          auth: authentication,
          accountBoundary: accountBoundary,
          billing: billing,
          videos: videos,
          preferences: preferences,
          backup: backup,
          journeys: journeys,
          progress: progress,
          healthSync: healthSync,
          onVaultDataChanged: onVaultErased ?? onSyncDomainData,
        ),
      ),
      GoRoute(
        path: '/profile/appearance',
        builder: (context, state) =>
            AppearanceSettingsPage(preferences: preferences),
      ),
      GoRoute(
        path: '/profile/units',
        builder: (context, state) =>
            MeasurementUnitsPage(preferences: preferences),
      ),
      GoRoute(
        path: '/profile/account-security',
        builder: (context, state) => AccountSecurityPage(
          auth: authentication,
          accountBoundary: accountBoundary,
        ),
      ),
      GoRoute(
        path: '/profile/delete-account',
        builder: (context, state) => DeleteAccountPage(
          auth: authentication,
          backup: backup,
          onVaultDataChanged: onVaultErased ?? onSyncDomainData,
        ),
      ),
      if (videos != null)
        GoRoute(
          path: '/profile/credits',
          builder: (context, state) => CreditsWalletPage(
            videos: videos,
            uid: authentication.uid ?? authentication.cachedUid ?? '',
          ),
        ),
      if (billing != null) ...[
        GoRoute(
          path: '/profile/billing-history',
          builder: (context, state) => BillingHistoryPage(
            billing: billing,
            uid: authentication.uid ?? authentication.cachedUid ?? '',
          ),
        ),
        GoRoute(
          path: '/profile/invoices',
          builder: (context, state) => InvoicesReceiptsPage(
            billing: billing,
            uid: authentication.uid ?? authentication.cachedUid ?? '',
          ),
        ),
        GoRoute(
          path: '/profile/restore-purchases',
          builder: (context, state) => RestorePurchasesPage(
            billing: billing,
            accountBoundary: accountBoundary,
          ),
        ),
      ],
      GoRoute(
        path: '/profile/terms',
        builder: (context, state) =>
            const LegalDocumentPage(kind: LegalDocumentKind.termsOfService),
      ),
      GoRoute(
        path: '/profile/privacy-policy',
        builder: (context, state) =>
            const LegalDocumentPage(kind: LegalDocumentKind.privacyPolicy),
      ),
      if (healthSync != null) ...[
        GoRoute(
          path: '/profile/health-sync',
          builder: (context, state) => HealthSyncPage(controller: healthSync),
        ),
        GoRoute(
          path: '/profile/health-sync/permissions',
          builder: (context, state) =>
              HealthPermissionsPage(controller: healthSync),
        ),
      ],
      if (billing != null)
        GoRoute(
          path: '/profile/plan-billing',
          builder: (context, state) => PlanBillingPage(
            accountBoundary: accountBoundary,
            billing: billing,
          ),
        ),
      GoRoute(
        path: '/profile/storage-backup',
        builder: (context, state) => ListenableBuilder(
          listenable: workspace,
          builder: (context, _) {
            if (workspace.stage != WorkspaceStage.ready ||
                backup == null ||
                journeys == null) {
              return WorkspaceShellPage(
                currentTab: SnaparaTab.home,
                workspace: workspace,
                auth: authentication,
                backup: backup,
                onVerifyOnline: onVerifyOnline,
              );
            }
            return StorageAndBackupPage(
              backup: backup,
              preferences: preferences,
              journeys: journeys,
              auth: authentication,
              onVaultDataChanged: onVaultErased ?? onSyncDomainData ?? () {},
            );
          },
        ),
      ),
      GoRoute(
        path: '/profile/privacy',
        builder: (context, state) => PrivacyTransparencyPage(
          backup: backup,
          preferences: preferences,
          journeys: journeys,
          progress: progress,
          onVaultDataChanged: onVaultErased ?? onSyncDomainData,
          checkDeviceLockAvailable:
              checkDeviceLockAvailable ??
              () async {
                final facts = await AndroidPrivateVaultGateway()
                    .readDevicePrivacyFacts();
                if (facts == null) return false;
                return facts.credentialConfigured ||
                    facts.biometricOrCredentialAvailable;
              },
        ),
      ),
      GoRoute(
        path: '/profile/notifications',
        builder: (context, state) => NotificationsPage(preferences: preferences),
      ),
      GoRoute(
        path: '/profile/about',
        builder: (context, state) => const AboutSupportPage(),
      ),
      GoRoute(
        path: '/showcase/consent',
        builder: (context, state) => SnaparaOnboardingConsentScreen(
          onContinue: () async {
            await preferences.saveCameraConsent(
              privacyAcknowledged: true,
              externalAiConsentGranted: true,
            );
            if (context.mounted) {
              context.go('/showcase');
            }
          },
        ),
      ),
      GoRoute(
        path: '/showcase',
        builder: (context, state) => _SnaparaShowcaseRouteHost(
          auth: authentication,
          accountBoundary: accountBoundary,
          preferences: preferences,
          journeys: journeys,
          lifestyle: lifestyle,
          billing: billing,
          checkDeviceLockAvailable: checkDeviceLockAvailable,
        ),
      ),
      GoRoute(
        path: '/showcase/paywall',
        builder: (context, state) => const SnaparaPaywallScreen(),
      ),
    ],
  );
}

class _SnaparaShowcaseRouteHost extends StatefulWidget {
  const _SnaparaShowcaseRouteHost({
    required this.auth,
    required this.accountBoundary,
    required this.preferences,
    this.journeys,
    this.lifestyle,
    this.billing,
    this.checkDeviceLockAvailable,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;
  final PreferencesController preferences;
  final JourneyController? journeys;
  final LifestyleController? lifestyle;
  final BillingController? billing;
  final Future<bool> Function()? checkDeviceLockAvailable;

  @override
  State<_SnaparaShowcaseRouteHost> createState() =>
      _SnaparaShowcaseRouteHostState();
}

class _SnaparaShowcaseRouteHostState extends State<_SnaparaShowcaseRouteHost> {
  late final SnaparaShowcaseController _controller = SnaparaShowcaseController(
    authGateway: AuthenticationControllerAdapter(widget.auth),
    vaultGateway: VaultLockControllerAdapter(
      preferences: widget.preferences,
      checkDeviceLockAvailable: widget.checkDeviceLockAvailable,
    ),
    progressRepository: ProgressNutritionControllerAdapter(
      journeys: widget.journeys,
      lifestyle: widget.lifestyle,
    ),
    billingGateway: BillingControllerAdapter(
      accountBoundary: widget.accountBoundary,
      billing: widget.billing,
    ),
  )..loadAll();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.viewState;
        if (state == SnaparaViewStateKind.loading ||
            state == SnaparaViewStateKind.appCheckError ||
            state == SnaparaViewStateKind.networkError) {
          return Scaffold(
            backgroundColor: const Color(0xFF000000),
            body: SnaparaStateView(
              kind: state!,
              onRetry: _controller.loadAll,
            ),
          );
        }
        return const SnaparaShowcaseShell();
      },
    );
  }
}

Widget _guardedFoodRoute(
  BuildContext context, {
  required WorkspaceController workspace,
  required JourneyController? journeys,
  required LifestyleController? lifestyle,
  required VoidCallback? onVerifyOnline,
  required Widget Function(Journey journey) readyBuilder,
}) => ListenableBuilder(
  listenable: workspace,
  builder: (context, _) {
    if (workspace.stage != WorkspaceStage.ready) {
      return WorkspaceShellPage(
        currentTab: SnaparaTab.smartCamera,
        workspace: workspace,
        onVerifyOnline: onVerifyOnline,
      );
    }
    final active = journeys?.activeJourney;
    if (lifestyle == null || active == null) {
      return _captureUnavailableFallback(context);
    }
    return readyBuilder(active);
  },
);

Widget _guardedCaptureRoute(
  BuildContext context, {
  required WorkspaceController workspace,
  required JourneyController? journeys,
  required ProductionCaptureController? capture,
  required VoidCallback? onVerifyOnline,
  required Widget Function(Journey journey) readyBuilder,
}) => ListenableBuilder(
  listenable: workspace,
  builder: (context, _) {
    if (workspace.stage != WorkspaceStage.ready) {
      return WorkspaceShellPage(
        currentTab: SnaparaTab.smartCamera,
        workspace: workspace,
        onVerifyOnline: onVerifyOnline,
      );
    }
    final active = journeys?.activeJourney;
    if (capture == null || active == null) {
      return _captureUnavailableFallback(context);
    }
    return readyBuilder(active);
  },
);

Widget _captureUnavailableFallback(BuildContext context) {
  final s = AppLocalizations.of(context);
  return SnaparaScaffold(
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaTopBar(
          leading: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(SnaparaTab.smartCamera.path);
              }
            },
          ),
        ),
        SnaparaState(
          kind: SnaparaStateKind.empty,
          title: s.startFirstJourneyTitle,
          message: s.startFirstJourneyBody,
          action: SnaparaAction(
            label: s.showcaseBack,
            onPressed: () => context.go(SnaparaTab.home.path),
          ),
        ),
      ],
    ),
  );
}
