import 'package:material_ui/material_ui.dart';

import '../domain/snapara_showcase_contracts.dart';
import 'snapara_state_views.dart';

/// Feature-owned ChangeNotifier coordinating auth, vault lock, check-in/nutrition
/// summaries, and billing/restore state for the Snapara showcase flow.
class SnaparaShowcaseController extends ChangeNotifier {
  SnaparaShowcaseController({
    required this.authGateway,
    required this.vaultGateway,
    required this.progressRepository,
    required this.billingGateway,
  });

  final SnaparaAuthGateway authGateway;
  final SnaparaVaultLockGateway vaultGateway;
  final SnaparaProgressNutritionRepository progressRepository;
  final SnaparaBillingGateway billingGateway;

  bool _disposed = false;
  bool _consentAccepted = false;
  SnaparaViewStateKind? _viewState = SnaparaViewStateKind.loading;
  String? _errorMessage;

  SnaparaAuthSession? _session;
  SnaparaVaultState? _vaultState;
  SnaparaCheckInSummary? _summary;
  SnaparaBillingStatus? _billingStatus;

  bool get consentAccepted => _consentAccepted;
  SnaparaViewStateKind? get viewState => _viewState;
  String? get errorMessage => _errorMessage;
  SnaparaAuthSession? get session => _session;
  SnaparaVaultState? get vaultState => _vaultState;
  SnaparaCheckInSummary? get summary => _summary;
  SnaparaBillingStatus? get billingStatus => _billingStatus;

  void acceptConsent() {
    _consentAccepted = true;
    _safeNotify();
  }

  Future<void> loadAll() async {
    _viewState = SnaparaViewStateKind.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      _session = await authGateway.readSession();
      _vaultState = await vaultGateway.readVaultState();
      _summary = await progressRepository.loadSummary();
      _billingStatus = await billingGateway.readBillingStatus();

      if (_session != null && !_session!.isOnline) {
        _viewState = SnaparaViewStateKind.offline;
      } else if ((_summary?.totalCheckIns ?? 0) == 0) {
        _viewState = SnaparaViewStateKind.empty;
      } else {
        _viewState = null;
      }
    } catch (error) {
      final msg = error.toString();
      _errorMessage = msg;
      _viewState = msg.toLowerCase().contains('app check')
          ? SnaparaViewStateKind.appCheckError
          : SnaparaViewStateKind.networkError;
    }
    _safeNotify();
  }

  Future<bool> toggleVaultLock(bool enabled) async {
    final current = _vaultState;
    if (enabled && current != null && !current.deviceLockAvailable) {
      return false;
    }
    final applied = await vaultGateway.setLockOnOpen(enabled);
    _vaultState = await vaultGateway.readVaultState();
    _safeNotify();
    return applied;
  }

  Future<void> restorePurchases() async {
    try {
      _billingStatus = await billingGateway.restorePurchases();
      _errorMessage = null;
    } catch (error) {
      final msg = error.toString();
      _errorMessage = msg;
      _viewState = msg.toLowerCase().contains('app check')
          ? SnaparaViewStateKind.appCheckError
          : SnaparaViewStateKind.networkError;
    }
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
