import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/snapara_components.dart';
import '../core/widgets/snapara_media.dart';
import '../core/widgets/snapara_scaffold.dart';
import '../features/authentication/domain/account_boundary.dart';
import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/auth_pages.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/authentication/presentation/local_authentication_page.dart';
import '../features/billing/presentation/billing_controller.dart';
import '../features/billing/presentation/plan_billing_page.dart';
import '../features/capture/domain/capture_media.dart';
import '../features/capture/presentation/production_archive_page.dart';
import '../features/capture/presentation/production_camera_page.dart';
import '../features/capture/presentation/production_capture_controller.dart';
import '../features/capture/presentation/production_compare_page.dart';
import '../features/capture/presentation/production_import_page.dart';
import '../features/journeys/domain/journey.dart';
import '../features/journeys/presentation/journey_controller.dart';
import '../features/lifestyle/presentation/lifestyle_controller.dart';
import '../features/progress/presentation/progress_controller.dart';
import '../features/reports/presentation/reports_controller.dart';
import '../features/reports/presentation/storage_backup_page.dart';
import '../features/reports/presentation/studio_movie_page.dart';
import '../features/reports/presentation/vault_backup_controller.dart';
import '../features/settings/presentation/notifications_page.dart';
import '../features/settings/presentation/preferences_controller.dart';
import '../features/timeline/presentation/today_controller.dart';
import '../features/workspace/domain/workspace_section.dart';
import '../features/workspace/presentation/about_support_page.dart';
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
  ProductionCaptureController? capture,
  DeviceCaptureDriver? captureDriver,
  ReportsController? reports,
  VaultBackupController? backup,
  VoidCallback? onSyncDomainData,
  VoidCallback? onVaultErased,
  Listenable? extraRefresh,
  bool Function()? allowsOfflineAccess,
  VoidCallback? onVerifyOnline,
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

  const publicRoutes = {'/sign-in', '/register', '/reset-password'};
  const verifyRoute = '/verify-email';

  return GoRouter(
    initialLocation: '/sign-in',
    refreshListenable: Listenable.merge([
      authentication,
      accountBoundary,
      workspace,
      ?extraRefresh,
    ]),
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (authentication.stage == AuthenticationStage.signedOut) {
        return publicRoutes.contains(location) ? null : '/sign-in';
      }
      final hasVerifiedSession =
          authentication.stage == AuthenticationStage.verified ||
          (authentication.stage == AuthenticationStage.unavailable &&
              (allowsOfflineAccess?.call() ?? false));
      if (!hasVerifiedSession || !accountBoundary.allowsProductAccess) {
        return location == verifyRoute ? null : verifyRoute;
      }
      if (location == '/' ||
          location == '/welcome' ||
          location == verifyRoute ||
          publicRoutes.contains(location)) {
        return SnaparaTab.today.path;
      }
      if ((location.startsWith('/capture') ||
              location.startsWith('/reports') ||
              location == '/profile' ||
              location.startsWith('/profile/')) &&
          (workspace.stage == WorkspaceStage.vaultLocked ||
              workspace.stage == WorkspaceStage.offlineExpired)) {
        return SnaparaTab.today.path;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        redirect: (context, state) => '/sign-in',
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => CredentialsPage(
          controller: authentication,
          registerMode: false,
          preferences: preferences,
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) =>
            CredentialsPage(controller: authentication, registerMode: true),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) =>
            ResetPasswordPage(controller: authentication),
      ),
      GoRoute(
        path: verifyRoute,
        builder: (context, state) => VerifyAndStatusPage(
          auth: authentication,
          accountBoundary: accountBoundary,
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
            capture: capture,
            reports: reports,
            onSyncDomainData: onSyncDomainData,
            onVerifyOnline: onVerifyOnline,
          ),
        ),
      GoRoute(
        path: '/capture/camera',
        builder: (context, state) {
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
              : 0;
          final facingParam = state.uri.queryParameters['facing'];
          final initialFacing = facingParam == CameraFacing.front.name
              ? CameraFacing.front
              : CameraFacing.rear;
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
                    initialPose: initialPose,
                    initialTimer: initialTimer,
                    initialFacing: initialFacing,
                    onPhotoSaved: onSyncDomainData ?? () {},
                  ),
          );
        },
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
                  isPro: accountBoundary.summary?.plan == PlanTier.pro,
                ),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => ProfilePage(
          auth: authentication,
          accountBoundary: accountBoundary,
          billing: billing,
          preferences: preferences,
          backup: backup,
          journeys: journeys,
          progress: progress,
          onVaultDataChanged: onVaultErased ?? onSyncDomainData,
        ),
      ),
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
                currentTab: SnaparaTab.today,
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
    ],
  );
}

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
        currentTab: SnaparaTab.capture,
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
                context.go(SnaparaTab.capture.path);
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
            onPressed: () => context.go(SnaparaTab.today.path),
          ),
        ),
      ],
    ),
  );
}
