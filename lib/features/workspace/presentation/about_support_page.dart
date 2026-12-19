import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/auth_pages.dart';
import 'snapara_tab_dock.dart';

typedef ExternalUriLauncher = Future<bool> Function(Uri uri);

class AboutSupportPage extends StatelessWidget {
  const AboutSupportPage({this.launchExternalUri, super.key});

  final ExternalUriLauncher? launchExternalUri;

  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';
  static const String supportEmail = 'support@snapara.app';
  static final Uri privacyUri = Uri.https('snapara.app', '/privacy');
  static final Uri termsUri = Uri.https('snapara.app', '/terms');
  static final Uri cookiesUri = Uri.https('snapara.app', '/cookies');
  static final Uri disclaimerUri = Uri.https('snapara.app', '/disclaimer');
  static final Uri subscriptionTermsUri = Uri.https(
    'snapara.app',
    '/subscription-terms',
  );
  static final Uri accessibilityUri = Uri.https(
    'snapara.app',
    '/accessibility',
  );
  static final Uri deleteAccountUri = Uri.https('snapara.app', '/delete-account');

  static bool isAllowedSnaparaUri(Uri uri) =>
      uri.scheme == 'https' && uri.host == 'snapara.app';

  Future<bool> _openValidatedUri(Uri uri) async {
    if (!isAllowedSnaparaUri(uri)) return false;
    try {
      final launcher = launchExternalUri;
      if (launcher != null) {
        return await launcher(uri);
      }
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _showInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
    String? copyValue,
    Uri? externalUri,
    String? secondaryRoute,
    String? secondaryRouteLabel,
  }) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: title,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(body, style: sheetCtx.readingText),
          if (secondaryRoute != null && secondaryRouteLabel != null) ...[
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: secondaryRouteLabel,
              icon: Icons.verified_user_outlined,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: () {
                Navigator.pop(sheetCtx);
                if (context.mounted) {
                  context.push(secondaryRoute);
                }
              },
            ),
          ],
          if (externalUri != null && isAllowedSnaparaUri(externalUri)) ...[
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: s.aboutOpenWebPageAction,
              icon: Icons.open_in_new_rounded,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: () async {
                final opened = await _openValidatedUri(externalUri);
                if (opened && sheetCtx.mounted) Navigator.pop(sheetCtx);
              },
            ),
          ],
          if (copyValue != null) ...[
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: copyValue,
              icon: Icons.copy_rounded,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: copyValue));
                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return SnaparaScaffold(
      header: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 16, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Row(
            children: [
              BackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/profile');
                  }
                },
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SnaparaBrandMark(size: 20),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.showcaseBrand,
                        overflow: TextOverflow.ellipsis,
                        style: context.readingText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.showcaseProfile,
                icon: const Icon(Icons.person_outline_rounded, size: 20),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(SnaparaSpace.minTarget),
                ),
                onPressed: () => context.go('/profile'),
              ),
            ],
          ),
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaHeading(s.settingsAboutAndSupport, page: true),
          const SizedBox(height: SnaparaSpace.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                s.aboutVersionBadge(appVersion, appBuildNumber),
                style: context.metadata.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Center(
            child: Column(
              children: [
                Container(
                  width: 82,
                  height: 82,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.surfaceContainer,
                    borderRadius: SnaparaShape.surface,
                    border: Border.all(
                      color: palette.primary.withValues(alpha: 0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.primary.withValues(alpha: 0.16),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const SnaparaBrandMark(size: 52),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Text(
                  s.showcaseBrand,
                  style: context.sectionTitle.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.showcaseWelcomeTitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(
            s.aboutAppLegalSection,
            style: context.metadata.copyWith(
              color: palette.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AboutRow(
                  title: s.aboutVersionLabel,
                  trailingValue: '$appVersion ($appBuildNumber)',
                ),
                for (final doc in [
                  (
                    icon: Icons.lock_outline_rounded,
                    title: s.aboutPrivacyPolicy,
                    body: s.aboutPrivacyPolicyBody,
                    uri: privacyUri,
                    route: '/profile/privacy',
                    tryLaunchFirst: false,
                  ),
                  (
                    icon: Icons.description_outlined,
                    title: s.aboutTermsOfService,
                    body: s.aboutTermsBody,
                    uri: termsUri,
                    route: null,
                    tryLaunchFirst: launchExternalUri != null,
                  ),
                  (
                    icon: Icons.cookie_outlined,
                    title: s.aboutCookiePolicy,
                    body: s.aboutCookiePolicyBody,
                    uri: cookiesUri,
                    route: null,
                    tryLaunchFirst: false,
                  ),
                  (
                    icon: Icons.info_outline_rounded,
                    title: s.aboutDisclaimer,
                    body: s.aboutDisclaimerBody,
                    uri: disclaimerUri,
                    route: null,
                    tryLaunchFirst: false,
                  ),
                  (
                    icon: Icons.workspace_premium_outlined,
                    title: s.aboutSubscriptionTerms,
                    body: s.aboutSubscriptionTermsBody,
                    uri: subscriptionTermsUri,
                    route: null,
                    tryLaunchFirst: false,
                  ),
                  (
                    icon: Icons.accessibility_new_rounded,
                    title: s.aboutAccessibility,
                    body: s.aboutAccessibilityBody,
                    uri: accessibilityUri,
                    route: null,
                    tryLaunchFirst: false,
                  ),
                  (
                    icon: Icons.delete_sweep_outlined,
                    title: s.aboutDataRetentionDeletion,
                    body: s.aboutDataRetentionBody,
                    uri: deleteAccountUri,
                    route: '/profile/privacy',
                    tryLaunchFirst: false,
                  ),
                ]) ...[
                  const SnaparaDivider(indent: SnaparaSpace.lg),
                  _AboutRow(
                    icon: doc.icon,
                    title: doc.title,
                    onTap: () async {
                      if (doc.tryLaunchFirst) {
                        final opened = await _openValidatedUri(doc.uri);
                        if (opened) return;
                      }
                      if (!context.mounted) return;
                      final router = GoRouter.maybeOf(context);
                      bool hasRoute(String path) =>
                          router?.configuration.routes.any(
                            (r) => r is GoRoute && r.path == path,
                          ) ??
                          false;
                      if (doc.uri == termsUri && hasRoute('/profile/terms')) {
                        context.push('/profile/terms');
                        return;
                      }
                      if (doc.uri == privacyUri &&
                          hasRoute('/profile/privacy-policy')) {
                        context.push('/profile/privacy-policy');
                        return;
                      }
                      await _showInfoSheet(
                        context,
                        title: doc.title,
                        body: doc.body,
                        copyValue: supportEmail,
                        externalUri: doc.uri,
                        secondaryRoute: doc.route,
                        secondaryRouteLabel: doc.route != null
                            ? s.aboutPrivacyVaultBoundariesButton
                            : null,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(
            s.aboutHelpSupportSection,
            style: context.metadata.copyWith(
              color: palette.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AboutRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: s.aboutSupportHelpCenter,
                  onTap: () => _showInfoSheet(
                    context,
                    title: s.aboutSupportHelpCenter,
                    body: '${s.privacyTransparencyBody}\n\n${s.privacyGuaranteeBody}',
                    copyValue: supportEmail,
                    externalUri: deleteAccountUri,
                  ),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _AboutRow(
                  title: s.aboutContactSupport,
                  subtitle: supportEmail,
                  onTap: () => _showInfoSheet(
                    context,
                    title: s.aboutContactSupport,
                    body: '${s.privacySupportLabel}\n$supportEmail',
                    copyValue: supportEmail,
                  ),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _AboutRow(
                  title: s.aboutFaq,
                  onTap: () => _showInfoSheet(
                    context,
                    title: s.aboutFaq,
                    body: s.aboutFaqBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(
            s.aboutCommunitySection,
            style: context.metadata.copyWith(
              color: palette.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AboutRow(
                  title: s.aboutOpenSourceLicenses,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: s.showcaseBrand,
                    applicationVersion: '$appVersion ($appBuildNumber)',
                  ),
                ),
                const SnaparaDivider(indent: SnaparaSpace.lg),
                _AboutRow(
                  title: s.aboutRateSnapara,
                  onTap: () => _showInfoSheet(
                    context,
                    title: s.aboutRateSnapara,
                    body: s.aboutRatePendingBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(
            s.weightMedicalDisclaimer,
            textAlign: TextAlign.center,
            style: context.metadata.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
      dock: const SnaparaTabDock(),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.title,
    this.icon,
    this.subtitle,
    this.trailingValue,
    this.onTap,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;
  final String? trailingValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaSpace.lg,
            vertical: SnaparaSpace.md,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow =
                  context.expandedText || constraints.maxWidth < 260;
              if (narrow && trailingValue != null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.readingText),
                    const SizedBox(height: 2),
                    Text(trailingValue!, style: context.secondaryText),
                  ],
                );
              }
              return Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: palette.onSurfaceVariant),
                    const SizedBox(width: SnaparaSpace.sm),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.readingText),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: context.metadata),
                        ],
                      ],
                    ),
                  ),
                  if (trailingValue != null) ...[
                    const SizedBox(width: SnaparaSpace.sm),
                    Flexible(
                      child: Text(
                        trailingValue!,
                        textAlign: TextAlign.end,
                        style: context.secondaryText,
                      ),
                    ),
                  ] else if (onTap != null) ...[
                    const SizedBox(width: SnaparaSpace.xs),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.onSurfaceVariant,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
