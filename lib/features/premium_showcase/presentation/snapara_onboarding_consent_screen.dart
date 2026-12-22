import 'package:material_ui/material_ui.dart';

import '../../onboarding/presentation/snapara_v2/snapara_v2_onboarding_flow.dart';

/// Snapara 2.0 Part 1 onboarding & auth flow wrapper for the showcase shell
/// and consent gate.
class SnaparaOnboardingConsentScreen extends StatelessWidget {
  const SnaparaOnboardingConsentScreen({this.onContinue, super.key});

  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2OnboardingFlow(onCompleted: onContinue);
  }
}
