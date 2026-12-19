import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'about_support_page.dart';
import 'snapara_tab_dock.dart';

enum LegalDocumentKind { termsOfService, privacyPolicy }

/// Screens 75 & 76 — Dedicated Terms of Service & Privacy Policy pages
/// localized across all 10 LTR languages.
class LegalDocumentPage extends StatelessWidget {
  const LegalDocumentPage({
    required this.kind,
    this.launchExternalUri,
    super.key,
  });

  final LegalDocumentKind kind;
  final ExternalUriLauncher? launchExternalUri;

  Future<void> _openWeb(Uri uri) async {
    if (!AboutSupportPage.isAllowedSnaparaUri(uri)) return;
    final launcher = launchExternalUri;
    if (launcher != null) {
      await launcher(uri);
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final isTerms = kind == LegalDocumentKind.termsOfService;
    final title = isTerms ? s.aboutTermsOfService : s.aboutPrivacyPolicy;
    final webUri = isTerms
        ? AboutSupportPage.termsUri
        : AboutSupportPage.privacyUri;

    final paragraphs = isTerms
        ? [
            s.legalTermsIntro,
            s.legalTermsLocalOwnership,
            s.aboutTermsBody,
            s.aboutSubscriptionTermsBody,
          ]
        : [
            s.legalPrivacyLocalFirst,
            s.legalPrivacyAccountBoundary,
            s.aboutPrivacyPolicyBody,
            s.privacyGuaranteeBody,
          ];

    return SnaparaScaffold(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaTopBar(
            leading: BackButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/profile/about');
                }
              },
            ),
            title: title,
          ),
          for (final text in paragraphs) ...[
            SnaparaSurface(child: Text(text, style: context.readingText)),
            const SizedBox(height: SnaparaSpace.md),
          ],
          SnaparaSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.aboutContactSupport, style: context.secondaryText),
                const SizedBox(height: 2),
                Text(
                  AboutSupportPage.supportEmail,
                  style: context.readingText.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.aboutOpenWebPageAction,
            icon: Icons.open_in_new_rounded,
            kind: SnaparaActionStyle.secondary,
            outlined: true,
            onPressed: () => _openWeb(webUri),
          ),
        ],
      ),
      dock: const SnaparaTabDock(),
    );
  }
}
