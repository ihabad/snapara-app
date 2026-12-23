import 'package:material_ui/material_ui.dart';

import '../../../authentication/presentation/authentication_controller.dart';
import '../../../private_storage/presentation/private_vault_session_controller.dart';
import 'snapara_v2_auth_screen.dart';
import 'snapara_v2_biometric_lock_screen.dart';
import 'snapara_v2_calibration_screen.dart';
import 'snapara_v2_goal_selection_screen.dart';
import 'snapara_v2_welcome_screen.dart';

/// Snapara 2.0 — Part 1 Onboarding & Auth Flow coordinator.
/// Connects screens 01 Welcome -> 02 Goal Selection -> 03 Calibration ->
/// 04 Sign In / Register -> 05 Biometric Lock.
class SnaparaV2OnboardingFlow extends StatefulWidget {
  const SnaparaV2OnboardingFlow({
    this.onCompleted,
    this.authController,
    this.vaultSession,
    super.key,
  });

  final VoidCallback? onCompleted;
  final AuthenticationController? authController;
  final PrivateVaultSessionController? vaultSession;

  @override
  State<SnaparaV2OnboardingFlow> createState() =>
      _SnaparaV2OnboardingFlowState();
}

class _SnaparaV2OnboardingFlowState extends State<SnaparaV2OnboardingFlow> {
  int _stepIndex = 0; // 0: Welcome, 1: Goal, 2: Calibration, 3: Auth, 4: Biometric
  bool _signInMode = false;
  SnaparaV2PrimaryGoal _selectedGoal = SnaparaV2PrimaryGoal.bodyComposition;
  double _heightCm = 182;
  double _weightKg = 78.4;
  int _activityLevel = 2;

  void _goTo(int step, {bool? signInMode}) {
    setState(() {
      _stepIndex = step.clamp(0, 4);
      if (signInMode != null) {
        _signInMode = signInMode;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stepIndex) {
      0 => SnaparaV2WelcomeScreen(
        onGetStarted: () => _goTo(1, signInMode: false),
        onSignIn: () => _goTo(3, signInMode: true),
      ),
      1 => SnaparaV2GoalSelectionScreen(
        selectedGoal: _selectedGoal,
        onSelectGoal: (g) => setState(() => _selectedGoal = g),
        onContinue: () => _goTo(2),
        onBack: () => _goTo(0),
      ),
      2 => SnaparaV2CalibrationScreen(
        heightCm: _heightCm,
        weightKg: _weightKg,
        activityLevel: _activityLevel,
        onHeightChanged: (v) => setState(() => _heightCm = v),
        onWeightChanged: (v) => setState(() => _weightKg = v),
        onActivityChanged: (v) => setState(() => _activityLevel = v),
        onContinue: () => _goTo(3, signInMode: false),
        onBack: () => _goTo(1),
      ),
      3 => SnaparaV2AuthScreen(
        authController: widget.authController,
        initialSignInMode: _signInMode,
        onContinueToBiometrics: () => _goTo(4),
        onBack: () => _goTo(_signInMode ? 0 : 2),
      ),
      _ => SnaparaV2BiometricLockScreen(
        vaultSession: widget.vaultSession,
        onComplete: () => widget.onCompleted?.call(),
      ),
    };
  }
}
