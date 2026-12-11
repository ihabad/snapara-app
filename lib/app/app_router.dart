import 'package:flutter/foundation.dart' show Listenable, VoidCallback;
import 'package:go_router/go_router.dart';

import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/auth_pages.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/authentication/presentation/local_authentication_page.dart';
import '../features/journeys/presentation/journey_controller.dart';
import '../features/lifestyle/presentation/lifestyle_controller.dart';
import '../features/progress/presentation/progress_controller.dart';
import '../features/settings/presentation/preferences_controller.dart';
import '../features/timeline/presentation/today_controller.dart';
import '../features/workspace/domain/workspace_section.dart';
import '../features/workspace/presentation/profile_page.dart';
import '../features/workspace/presentation/workspace_controller.dart';
import '../features/workspace/presentation/workspace_shell_page.dart';

GoRouter createAppRouter({
  required AuthenticationController authentication,
  required AccountBoundaryController accountBoundary,
  required PreferencesController preferences,
  required WorkspaceController workspace,
  JourneyController? journeys,
  TodayController? today,
  LifestyleController? lifestyle,
  ProgressController? progress,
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
    refreshListenable: extraRefresh == null
        ? Listenable.merge([authentication, accountBoundary])
        : Listenable.merge([authentication, accountBoundary, extraRefresh]),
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
            onSyncDomainData: onSyncDomainData,
            onVerifyOnline: onVerifyOnline,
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
