import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/snapara_components.dart';
import '../core/widgets/snapara_media.dart';
import '../core/widgets/snapara_scaffold.dart';
import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/auth_pages.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/authentication/presentation/local_authentication_page.dart';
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
import '../features/settings/presentation/preferences_controller.dart';
import '../features/timeline/presentation/today_controller.dart';
import '../features/workspace/domain/workspace_section.dart';
import '../features/workspace/presentation/profile_page.dart';
import '../features/workspace/presentation/workspace_controller.dart';
import '../features/workspace/presentation/workspace_shell_page.dart';
import '../l10n/generated/app_localizations.dart';

GoRouter createAppRouter({
  required AuthenticationController authentication,
  required AccountBoundaryController accountBoundary,
  required PreferencesController preferences,
  required WorkspaceController workspace,
  JourneyController? journeys,
  TodayController? today,
  LifestyleController? lifestyle,
  ProgressController? progress,
  ProductionCaptureController? capture,
  DeviceCaptureDriver? captureDriver,
  VoidCallback? onSyncDomainData,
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

  const publicRoutes = {'/welcome', '/sign-in', '/register', '/reset-password'};
  const verifyRoute = '/verify-email';

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: Listenable.merge([
      authentication,
      accountBoundary,
      workspace,
      ?extraRefresh,
    ]),
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (authentication.stage == AuthenticationStage.signedOut) {
        return publicRoutes.contains(location) ? null : '/welcome';
      }
      final hasVerifiedSession =
          authentication.stage == AuthenticationStage.verified ||
          (authentication.stage == AuthenticationStage.unavailable &&
              (allowsOfflineAccess?.call() ?? false));
      if (!hasVerifiedSession || !accountBoundary.allowsProductAccess) {
        return location == verifyRoute ? null : verifyRoute;
      }
      if (location == '/' ||
          location == verifyRoute ||
          publicRoutes.contains(location)) {
        return SnaparaTab.today.path;
      }
      if (location.startsWith('/capture') &&
          (workspace.stage == WorkspaceStage.vaultLocked ||
              workspace.stage == WorkspaceStage.offlineExpired)) {
        return SnaparaTab.today.path;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => WelcomePage(preferences: preferences),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) =>
            CredentialsPage(controller: authentication, registerMode: false),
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
            journeys: journeys,
            today: today,
            lifestyle: lifestyle,
            progress: progress,
            capture: capture,
            onSyncDomainData: onSyncDomainData,
            onVerifyOnline: onVerifyOnline,
          ),
        ),
      GoRoute(
        path: '/capture/camera',
        builder: (context, state) => _guardedCaptureRoute(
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
                  onPhotoSaved: onSyncDomainData ?? () {},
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
        path: '/profile',
        builder: (context, state) => ProfilePage(
          auth: authentication,
          accountBoundary: accountBoundary,
          preferences: preferences,
        ),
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
