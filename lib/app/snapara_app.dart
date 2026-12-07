import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/authentication/data/authentication_repository.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';

class MyApp extends StatefulWidget {
  const MyApp({this.authentication, super.key});

  final AuthenticationRepository? authentication;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _authentication = switch (widget.authentication) {
    final repository? => AuthenticationController(repository),
    null => null,
  };
  late final _router = createAppRouter(authentication: _authentication);

  @override
  void dispose() {
    _router.dispose();
    _authentication?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: _router,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
    );
  }
}
