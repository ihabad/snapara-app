import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/authentication/data/authentication_repository.dart';
import '../features/authentication/domain/account_boundary.dart';
import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/settings/data/preferences_repository.dart';
import '../features/settings/presentation/preferences_controller.dart';
import '../features/workspace/data/workspace_repository.dart';
import '../features/workspace/presentation/workspace_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';

class MyApp extends StatefulWidget {
  const MyApp({
    required this.authentication,
    this.accountBoundary = const PendingRemoteAccountBoundaryRepository(),
    this.preferences,
    this.workspace = const PendingLocalVaultWorkspaceRepository(),
    this.emulatorPreview = false,
    super.key,
  });

  final AuthenticationRepository authentication;
  final AccountBoundaryRepository accountBoundary;
  final PreferencesRepository? preferences;
  final WorkspaceRepository workspace;
  final bool emulatorPreview;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _authentication = AuthenticationController(widget.authentication);
  late final _accountBoundary = AccountBoundaryController(
    widget.accountBoundary,
  );
  late final _preferences = PreferencesController(
    widget.preferences ?? LocalMemoryPreferencesRepository(),
  );
  late final _workspace = WorkspaceController(widget.workspace);
  late final _router = createAppRouter(
    authentication: _authentication,
    accountBoundary: _accountBoundary,
    preferences: _preferences,
    workspace: _workspace,
    emulatorPreview: widget.emulatorPreview,
  );

  @override
  void initState() {
    super.initState();
    _authentication.addListener(_syncAccountState);
    _accountBoundary.addListener(_syncWorkspaceState);
    _syncAccountState();
  }

  void _syncAccountState() {
    if (widget.emulatorPreview) return;
    final uid = _authentication.uid;
    unawaited(_accountBoundary.syncForUser(uid));
  }

  void _syncWorkspaceState() {
    if (widget.emulatorPreview) return;
    final uid = _accountBoundary.allowsProductAccess
        ? _authentication.uid
        : null;
    unawaited(_workspace.loadForUser(uid));
  }

  @override
  void dispose() {
    _authentication.removeListener(_syncAccountState);
    _accountBoundary.removeListener(_syncWorkspaceState);
    _router.dispose();
    _workspace.dispose();
    _preferences.dispose();
    _accountBoundary.dispose();
    _authentication.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        routerConfig: _router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _preferences.themeMode,
        locale: _preferences.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
      ),
    );
  }
}
