import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/authentication/data/authentication_repository.dart';
import '../features/authentication/domain/account_boundary.dart';
import '../features/authentication/presentation/account_boundary_controller.dart';
import '../features/authentication/presentation/authentication_controller.dart';
import '../features/billing/data/billing_repository.dart';
import '../features/billing/presentation/billing_controller.dart';
import '../features/capture/data/vault_capture_repository.dart';
import '../features/capture/domain/capture_media.dart';
import '../features/capture/domain/food_scanner.dart';
import '../features/capture/presentation/production_capture_controller.dart';
import '../features/health/domain/health_sync.dart';
import '../features/health/presentation/health_sync_controller.dart';
import '../features/journeys/data/journey_repository.dart';
import '../features/journeys/presentation/journey_controller.dart';
import '../features/lifestyle/data/lifestyle_repository.dart';
import '../features/lifestyle/presentation/lifestyle_controller.dart';
import '../features/mirror/domain/mirror_models.dart';
import '../features/mirror/presentation/mirror_controller.dart';
import '../features/private_storage/data/android_private_vault.dart';
import '../features/private_storage/presentation/private_vault_session_controller.dart';
import '../features/progress/data/progress_repository.dart';
import '../features/progress/presentation/progress_controller.dart';
import '../features/reports/data/vault_studio_repository.dart';
import '../features/reports/domain/studio_models.dart';
import '../features/reports/presentation/reports_controller.dart';
import '../features/reports/presentation/vault_backup_controller.dart';
import '../features/settings/data/preferences_repository.dart';
import '../features/settings/domain/app_preferences.dart';
import '../features/settings/presentation/preferences_controller.dart';
import '../features/timeline/data/timeline_repository.dart';
import '../features/timeline/presentation/today_controller.dart';
import '../features/videos/domain/transformation_video.dart';
import '../features/videos/presentation/transformation_video_controller.dart';
import '../features/workspace/data/workspace_repository.dart';
import '../features/workspace/domain/workspace_section.dart';
import '../features/workspace/presentation/workspace_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';

class MyApp extends StatefulWidget {
  const MyApp({
    required this.authentication,
    this.accountBoundary = const PendingRemoteAccountBoundaryRepository(),
    this.remoteLifecycle,
    this.billing = const PendingBillingRepository(),
    this.preferences,
    this.workspace,
    this.vaultGateway,
    this.captureRepository,
    this.captureDriver,
    this.foodEstimator = const UnavailableFoodScanEstimator(),
    this.mirrorSimulator = const UnavailableMirrorSimulationService(),
    this.voiceTranscriber = const UnavailableHabitVoiceTranscriber(),
    this.habitOrganizer = const LocalHabitDraftOrganizer(),
    this.healthSyncRepository,
    this.creditsRepository = const PendingRemoteCreditsRepository(),
    this.studioRepository,
    this.backupRepository,
    this.observeAppLifecycle = true,
    this.emulatorPreview = false,
    super.key,
  });

  final AuthenticationRepository authentication;
  final AccountBoundaryRepository accountBoundary;
  final RemoteAccountLifecycleGateway? remoteLifecycle;
  final BillingRepository billing;
  final PreferencesRepository? preferences;
  final WorkspaceRepository? workspace;
  final PrivateVaultGateway? vaultGateway;
  final ProductionCaptureRepository? captureRepository;
  final DeviceCaptureDriver? captureDriver;
  final FoodScanEstimator foodEstimator;
  final MirrorSimulationService mirrorSimulator;
  final HabitVoiceTranscriber voiceTranscriber;
  final HabitAiOrganizer habitOrganizer;
  final HealthSyncRepository? healthSyncRepository;
  final CreditsRepository creditsRepository;
  final StudioRepository? studioRepository;
  final BackupAndDeletionRepository? backupRepository;
  final bool observeAppLifecycle;
  final bool emulatorPreview;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _authentication = AuthenticationController(widget.authentication);
  late final _accountBoundary = AccountBoundaryController(
    widget.accountBoundary,
  );
  late final _billing = BillingController(
    widget.billing,
    onAccountVerifiedRefresh: _accountBoundary.retry,
  );
  late final _preferences = PreferencesController(
    widget.preferences ?? AndroidPreferencesRepository(),
  );
  late final PrivateVaultSessionController? _vaultSession =
      widget.vaultGateway == null
      ? null
      : PrivateVaultSessionController(
          widget.vaultGateway!,
          observeAppLifecycle: widget.observeAppLifecycle,
        );
  late final PrivateCatalogGateway? _catalogGateway =
      widget.vaultGateway is PrivateCatalogGateway
      ? widget.vaultGateway! as PrivateCatalogGateway
      : null;
  late final JourneyController? _journeys = _catalogGateway == null
      ? null
      : JourneyController(VaultJourneyRepository(_catalogGateway));
  late final TodayController? _today = _catalogGateway == null
      ? null
      : TodayController(VaultTimelineRepository(_catalogGateway));
  late final LifestyleController? _lifestyle = _catalogGateway == null
      ? null
      : LifestyleController(VaultLifestyleRepository(_catalogGateway));
  late final ProgressController? _progress = _catalogGateway == null
      ? null
      : ProgressController(VaultProgressRepository(_catalogGateway));
  late final MirrorController _mirror = MirrorController(
    simulator: widget.mirrorSimulator,
    voiceTranscriber: widget.voiceTranscriber,
    habitOrganizer: widget.habitOrganizer,
  );
  late final HealthSyncController _healthSync = HealthSyncController(
    widget.healthSyncRepository ?? MethodChannelHealthSyncRepository(),
  );
  late final TransformationVideoController _videos =
      TransformationVideoController(credits: widget.creditsRepository);
  late final ProductionCaptureRepository? _captureRepository =
      widget.captureRepository ??
      (_catalogGateway == null
          ? null
          : VaultCaptureRepository(_catalogGateway));
  late final ProductionCaptureController? _capture = _captureRepository == null
      ? null
      : ProductionCaptureController(_captureRepository);
  late final DeviceCaptureDriver? _captureDriver =
      widget.captureDriver ??
      (_captureRepository == null ? null : ProductionCameraDriver());
  late final VaultStudioAndBackupRepository? _defaultStudioAndBackup =
      _catalogGateway == null
      ? null
      : VaultStudioAndBackupRepository(
          _catalogGateway,
          deleteRemoteAccount: widget.remoteLifecycle?.deleteRemoteAccount,
        );
  late final StudioRepository? _studioRepository =
      widget.studioRepository ?? _defaultStudioAndBackup;
  late final BackupAndDeletionRepository? _backupRepository =
      widget.backupRepository ?? _defaultStudioAndBackup;
  late final ReportsController? _reports = _studioRepository == null
      ? null
      : ReportsController(_studioRepository);
  late final VaultBackupController? _backup = _backupRepository == null
      ? null
      : VaultBackupController(_backupRepository);

  late final _workspace = WorkspaceController(
    widget.workspace ??
        (_vaultSession != null
            ? VaultWorkspaceRepository(
                session: _vaultSession,
                isOnlineVerified: () =>
                    _authentication.stage == AuthenticationStage.verified,
                requireBiometricUnlock: () => _preferences.lockVaultOnAppOpen,
              )
            : const PendingLocalVaultWorkspaceRepository()),
  );
  final ValueNotifier<int> _offlineAccessRevision = ValueNotifier<int>(0);
  String? _lastKnownUid;
  String? _offlineAuthorizedUid;
  String? _syncedJourneyId;
  int _offlineCheckGeneration = 0;
  bool _wasPreferencesLoaded = false;

  late final _router = createAppRouter(
    authentication: _authentication,
    accountBoundary: _accountBoundary,
    billing: _billing,
    preferences: _preferences,
    workspace: _workspace,
    journeys: _journeys,
    today: _today,
    lifestyle: _lifestyle,
    progress: _progress,
    mirror: _mirror,
    healthSync: _healthSync,
    videos: _videos,
    capture: _capture,
    captureDriver: _captureDriver,
    foodEstimator: widget.foodEstimator,
    reports: _reports,
    backup: _backup,
    onSyncDomainData: _syncDomainControllers,
    onVaultErased: _handleVaultResetOrRestore,
    extraRefresh: _offlineAccessRevision,
    allowsOfflineAccess: () =>
        _offlineAuthorizedUid != null &&
        _offlineAuthorizedUid == _authentication.cachedUid,
    onVerifyOnline: _verifyOnlineAndRetry,
    emulatorPreview: widget.emulatorPreview,
  );

  @override
  void initState() {
    super.initState();
    _wasPreferencesLoaded = _preferences.loaded;
    _preferences.addListener(_onPreferencesChanged);
    _authentication.addListener(_syncAccountState);
    _accountBoundary.addListener(_syncWorkspaceState);
    _vaultSession?.addListener(_onVaultSessionChanged);
    _workspace.addListener(_onWorkspaceChanged);
    _journeys?.addListener(_onJourneysChanged);
    _syncAccountState();
  }

  void _onPreferencesChanged() {
    if (_wasPreferencesLoaded || !_preferences.loaded) return;
    _wasPreferencesLoaded = true;
    _syncWorkspaceState();
  }

  void _syncAccountState() {
    if (widget.emulatorPreview) return;
    final stage = _authentication.stage;
    if (stage == AuthenticationStage.verified) {
      final uid = _authentication.uid;
      _offlineCheckGeneration++;
      if (_offlineAuthorizedUid != null) {
        _offlineAuthorizedUid = null;
        _offlineAccessRevision.value++;
      }
      _lastKnownUid = uid;
      if (_vaultSession != null) {
        unawaited(_vaultSession.setSecureWindow(true));
        unawaited(_vaultSession.syncAccount(uid, onlineVerified: true));
      }
      unawaited(_accountBoundary.syncForUser(uid));
      unawaited(_videos.refreshCredits(uid));
      return;
    }

    if (stage == AuthenticationStage.signedOut ||
        stage == AuthenticationStage.unverified) {
      _offlineCheckGeneration++;
      if (_offlineAuthorizedUid != null) {
        _offlineAuthorizedUid = null;
        _offlineAccessRevision.value++;
      }
      final revokeUid = _lastKnownUid;
      _lastKnownUid = null;
      _clearDomainControllers();
      if (_vaultSession != null) {
        unawaited(_vaultSession.setSecureWindow(false));
        if (revokeUid != null) {
          unawaited(_vaultSession.revokeAndClearAccount(revokeUid));
        } else {
          unawaited(_vaultSession.clearAllOfflineGrantsOnSignOut());
        }
      }
      unawaited(_accountBoundary.syncForUser(null));
      return;
    }

    if (stage == AuthenticationStage.unavailable) {
      final cachedUid = _authentication.cachedUid;
      if (cachedUid != null && _vaultSession != null) {
        _lastKnownUid = cachedUid;
        unawaited(_evaluateOfflineAccess(cachedUid));
      } else {
        _offlineCheckGeneration++;
        if (_offlineAuthorizedUid != null) {
          _offlineAuthorizedUid = null;
          _offlineAccessRevision.value++;
        }
        _clearDomainControllers();
        unawaited(_vaultSession?.setSecureWindow(false));
        unawaited(_accountBoundary.syncForUser(null));
      }
    }
  }

  Future<void> _evaluateOfflineAccess(String uid) async {
    final session = _vaultSession;
    if (session == null) return;
    final generation = ++_offlineCheckGeneration;
    final allowed = await session.hasValidOfflineGrant(uid);
    if (!mounted || generation != _offlineCheckGeneration) return;
    final nextOfflineUid = allowed ? uid : null;
    if (_offlineAuthorizedUid != nextOfflineUid) {
      _offlineAuthorizedUid = nextOfflineUid;
      _offlineAccessRevision.value++;
    }
    unawaited(session.setSecureWindow(allowed));
    await _accountBoundary.syncForUser(nextOfflineUid);
  }

  void _syncWorkspaceState() {
    if (widget.emulatorPreview) return;
    if (widget.vaultGateway != null && !_preferences.loaded) return;
    final effectiveUid = _accountBoundary.allowsProductAccess
        ? (_authentication.uid ?? _offlineAuthorizedUid)
        : null;
    unawaited(_workspace.loadForUser(effectiveUid));
  }

  void _onWorkspaceChanged() {
    if (widget.emulatorPreview || _catalogGateway == null) return;
    if (_workspace.stage == WorkspaceStage.ready &&
        (_workspace.overview?.localVaultReady ?? false)) {
      unawaited(_journeys?.load());
    } else {
      _clearDomainControllers();
    }
  }

  void _onJourneysChanged() {
    if (widget.emulatorPreview || _journeys == null) return;
    if (_workspace.stage != WorkspaceStage.ready) return;
    final activeId = _journeys.activeJourney?.id;
    final missingLifestyleOrProgress =
        (_lifestyle?.error != null || _progress?.error != null);
    if (activeId == _syncedJourneyId &&
        _today?.summary != null &&
        !missingLifestyleOrProgress) {
      return;
    }
    _syncDomainControllers();
  }

  void _syncDomainControllers() {
    if (_workspace.stage != WorkspaceStage.ready || _journeys == null) return;
    final activeId = _journeys.activeJourney?.id;
    _syncedJourneyId = activeId;
    unawaited(_today?.load(journeyId: activeId));
    unawaited(_lifestyle?.load(journeyId: activeId));
    unawaited(_progress?.load(journeyId: activeId));
    unawaited(_capture?.loadForJourney(activeId));
    unawaited(_capture?.loadTrash(journeyId: activeId));
    if (_backup != null && _backup.diagnosticsError != null) {
      unawaited(_backup.loadDiagnostics());
    }
    _reports?.seedDefaultPrivacy(
      ExportPrivacyOptions(
        facePrivacyMode: _preferences.facePrivacyMode,
        hideIdentity: _preferences.hideIdentityOnExport,
        hideDates: _preferences.hideDatesOnExport,
        hideWeight: true,
      ),
    );
    unawaited(
      _reports?.load(
        journeyId: activeId,
        includeWeight: !_preferences.hideWeightTracking,
        journeyStart: _journeys.activeJourney?.startedAt,
      ),
    );
  }

  void _handleVaultResetOrRestore() {
    _clearDomainControllers();
    final vaultReady =
        _workspace.stage == WorkspaceStage.ready &&
        (_vaultSession?.isVaultOpen ?? true);
    if (vaultReady) {
      unawaited(_journeys?.load());
      unawaited(_backup?.loadDiagnostics());
    } else {
      unawaited(_workspace.retry());
    }
  }

  void _clearDomainControllers() {
    _syncedJourneyId = null;
    _journeys?.clear();
    _today?.clear();
    _lifestyle?.clear();
    _progress?.clear();
    _mirror.clear();
    _healthSync.clear();
    _videos.clear();
    _capture?.clear();
    _reports?.clear();
    _backup?.clear();
    unawaited(_captureDriver?.close() ?? Future.value());
    unawaited(_captureRepository?.close() ?? Future.value());
  }

  void _onVaultSessionChanged() {
    final session = _vaultSession;
    if (session == null || widget.emulatorPreview) return;
    if (!session.isVaultOpen && _workspace.stage == WorkspaceStage.ready) {
      _clearDomainControllers();
      _workspace.lockFromLifecycle();
      if (session.isForeground &&
          !_preferences.lockVaultOnAppOpen &&
          !session.userCanceledLastPrompt) {
        _syncWorkspaceState();
      }
      return;
    }
    if (session.isForeground &&
        _workspace.stage == WorkspaceStage.vaultLocked &&
        !session.userCanceledLastPrompt) {
      _syncWorkspaceState();
    }
  }

  void _verifyOnlineAndRetry() {
    unawaited(_authentication.refresh());
    unawaited(_accountBoundary.retry());
    unawaited(_workspace.retry());
  }

  @override
  void dispose() {
    _preferences.removeListener(_onPreferencesChanged);
    _authentication.removeListener(_syncAccountState);
    _accountBoundary.removeListener(_syncWorkspaceState);
    _vaultSession?.removeListener(_onVaultSessionChanged);
    _workspace.removeListener(_onWorkspaceChanged);
    _journeys?.removeListener(_onJourneysChanged);
    _router.dispose();
    _offlineAccessRevision.dispose();
    _backup?.dispose();
    _reports?.dispose();
    _capture?.dispose();
    if (widget.captureDriver == null) {
      unawaited(_captureDriver?.close() ?? Future.value());
    }
    if (widget.captureRepository == null) {
      unawaited(_captureRepository?.close() ?? Future.value());
    }
    _progress?.dispose();
    _mirror.dispose();
    _healthSync.dispose();
    _videos.dispose();
    _lifestyle?.dispose();
    _today?.dispose();
    _journeys?.dispose();
    _workspace.dispose();
    _vaultSession?.dispose();
    _preferences.dispose();
    _billing.dispose();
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
        supportedLocales: AppPreferences.supportedLocales,
        localeListResolutionCallback: (locales, supported) =>
            AppPreferences.resolveDeviceLocale(locales),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
      ),
    );
  }
}
