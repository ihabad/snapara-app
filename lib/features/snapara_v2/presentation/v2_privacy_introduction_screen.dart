import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 07 — Snapara 2.0 Privacy Introduction.
///
/// Centered lock badge, `Private by design. Personal by nature.` headline,
/// 4 compact promise rows, optional-permissions note, `Continue ->` CTA, and
/// `How privacy works` link.
class V2PrivacyIntroductionScreen extends StatelessWidget {
  const V2PrivacyIntroductionScreen({
    this.onContinue,
    super.key,
  });

  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final promises = [
      (Icons.smartphone_outlined, s.v2PrivacyIntroRow1),
      (Icons.add_photo_alternate_outlined, s.v2PrivacyIntroRow2),
      (Icons.auto_awesome_outlined, s.v2PrivacyIntroRow3),
      (Icons.delete_outline_rounded, s.v2PrivacyIntroRow4),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(
        progress: 0.62,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(SnaparaV2Routes.personalization);
          }
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.lg),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.obsidian,
                shape: BoxShape.circle,
                border: Border.all(
                  color: SnaparaV2Colors.lime.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: SnaparaV2Colors.lime.withValues(alpha: 0.18),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: SnaparaV2Colors.lime,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          Text(
            s.v2PrivacyIntroTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              height: 1.15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < promises.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaV2Space.lg,
                      vertical: SnaparaV2Space.md + 2,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          promises[i].$1,
                          size: 19,
                          color: SnaparaV2Colors.limeSoft,
                        ),
                        const SizedBox(width: SnaparaV2Space.md),
                        Expanded(
                          child: Text(
                            promises[i].$2,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < promises.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: SnaparaV2Colors.hairline,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: SnaparaV2Colors.limeSoft,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  s.v2PrivacyIntroPermissionsNote,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2CreateAccountSubmit,
            icon: Icons.arrow_forward_rounded,
            onPressed:
                onContinue ?? () => context.go(SnaparaV2Routes.magicImport),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  backgroundColor: SnaparaV2Colors.surfaceElevated,
                  title: Text(
                    s.v2PrivacyIntroHowItWorks,
                    style: const TextStyle(color: SnaparaV2Colors.textPrimary),
                  ),
                  content: Text(
                    s.privacyGuaranteeBody,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textSecondary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(
                        MaterialLocalizations.of(dialogContext).okButtonLabel,
                        style: const TextStyle(color: SnaparaV2Colors.lime),
                      ),
                    ),
                  ],
                ),
              );
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textPrimary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2PrivacyIntroHowItWorks),
          ),
        ],
      ),
    );
  }
}
