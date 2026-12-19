import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';

/// Screen 13 — Camera Privacy Consent.
/// Discloses on-device SQLCipher/libsodium encryption and requires explicit
/// opt-in consent before any external AI processing (unchecked by default).
class CameraPrivacyConsentPage extends StatefulWidget {
  const CameraPrivacyConsentPage({
    required this.preferences,
    this.returnToPrevious = false,
    super.key,
  });

  final PreferencesController preferences;
  final bool returnToPrevious;

  @override
  State<CameraPrivacyConsentPage> createState() =>
      _CameraPrivacyConsentPageState();
}

class _CameraPrivacyConsentPageState extends State<CameraPrivacyConsentPage> {
  late bool _allowExternalAi = widget.preferences.externalAiConsentGranted;

  void _confirm() {
    unawaited(
      widget.preferences.saveCameraConsent(
        privacyAcknowledged: true,
        externalAiConsentGranted: _allowExternalAi,
      ),
    );
    if (widget.returnToPrevious && context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaTab.smartCamera.path);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaTab.home.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return SnaparaScaffold(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
            child: SnaparaTopBar(
              leading: SnaparaIconButton(
                label: s.showcaseBack,
                icon: Icons.arrow_back_ios_new_rounded,
                onPressed: _back,
              ),
              trailing: const SizedBox(width: SnaparaSpace.minTarget),
            ),
          ),
          const SnaparaDivider(),
        ],
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaSpace.md),
          const Center(child: SnaparaBrandMark(size: 48, framedOnDark: true)),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(
            s.onboardingConsentTitle,
            page: true,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Text(
            s.onboardingConsentSubtitle,
            textAlign: TextAlign.center,
            style: context.secondaryText,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              borderRadius: SnaparaShape.card,
              border: Border.all(color: context.hairlineColor),
              boxShadow: context.subtleCardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(SnaparaSpace.xl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 22,
                    color: context.accentInk,
                  ),
                  const SizedBox(width: SnaparaSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.onboardingConsentLocalTitle,
                          style: context.cardTitle,
                        ),
                        const SizedBox(height: SnaparaSpace.xs),
                        Text(
                          s.onboardingConsentLocalBody,
                          style: context.secondaryText,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          Material(
            color: palette.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: SnaparaShape.card,
              side: BorderSide(color: context.hairlineColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(SnaparaSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 22,
                        color: palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: SnaparaSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.onboardingConsentAiTitle,
                              style: context.cardTitle,
                            ),
                            const SizedBox(height: SnaparaSpace.xs),
                            Text(
                              s.onboardingConsentAiBody,
                              style: context.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                  const SnaparaDivider(),
                  const SizedBox(height: SnaparaSpace.xs),
                  SnaparaSwitchRow(
                    label: s.onboardingConsentAiToggle,
                    value: _allowExternalAi,
                    onChanged: (next) =>
                        setState(() => _allowExternalAi = next),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.onboardingConsentContinueAction,
            onPressed: _confirm,
          ),
        ],
      ),
    );
  }
}
