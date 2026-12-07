import 'package:go_router/go_router.dart';

import '../features/authentication/presentation/authentication_controller.dart';
import '../features/authentication/presentation/local_authentication_page.dart';
import '../features/counter/presentation/counter_page.dart';

GoRouter createAppRouter({AuthenticationController? authentication}) {
  if (authentication == null) {
    return GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const CounterPage()),
      ],
    );
  }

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
