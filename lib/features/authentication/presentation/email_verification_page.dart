import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_otp_field.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/account_boundary.dart';
import 'account_boundary_controller.dart';
import 'auth_shared.dart';
import 'authentication_controller.dart';
import 'splash_page.dart';

/// Screen 05 — Email Verification (and fail-closed account status gate).
/// Displays destination email, 6-digit OTP input with autofill support,
/// Verify, Resend Code, Edit Email, and explicit loading/expired/invalid states.
/// Routes directly to Home on verified success without a mandatory questionnaire.
class VerifyAndStatusPage extends StatefulWidget {
  const VerifyAndStatusPage({
    required this.auth,
    required this.accountBoundary,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;

  @override
  State<VerifyAndStatusPage> createState() => _VerifyAndStatusPageState();
}

class _VerifyAndStatusPageState extends State<VerifyAndStatusPage> {
  final _codeController = TextEditingController();
  String? _localCodeError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final s = AppLocalizations.of(context);
    final code = _codeController.text.trim();
    if (code.length < 6) {
      setState(() => _localCodeError = s.authCodeRequired);
      return;
    }
    setState(() => _localCodeError = null);
    FocusScope.of(context).unfocus();
    await widget.auth.verifyEmailCode(code);
  }

  Future<void> _goBack() async {
    setState(() => _localCodeError = null);
    final target = await widget.auth.returnFromPendingVerification();
    // Primary navigation is handled race-free by GoRouter via
    // `authentication.pendingSignedOutRoute` even when this page unmounts
    // during `/splash`; keep direct navigation as fallback outside GoRouter.
    if (target != null && mounted && GoRouter.maybeOf(context) != null) {
      context.go(target);
    }
  }

  Future<void> _editEmail() async {
    setState(() => _localCodeError = null);
    final signedOut = await widget.auth.editPendingEmail();
    // Primary navigation is handled race-free by GoRouter via
    // `authentication.pendingSignedOutRoute` even when this page unmounts
    // during `/splash`; keep direct navigation as fallback outside GoRouter.
    if (signedOut && mounted && GoRouter.maybeOf(context) != null) {
      context.go('/register');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.auth;
    final accountBoundary = widget.accountBoundary;

    return ListenableBuilder(
      listenable: Listenable.merge([auth, accountBoundary]),
      builder: (context, _) {
        final isInitialSplash =
            auth.stage == AuthenticationStage.checking ||
            auth.stage == AuthenticationStage.signedOut ||
            (auth.stage == AuthenticationStage.verified &&
                accountBoundary.stage == AccountBoundaryStage.loading);
        if (isInitialSplash) {
          return const AuthSplashPage();
        }

        if (auth.stage == AuthenticationStage.unverified) {
          return _buildEmailOtpScaffold(context, s, auth);
        }
        return _buildAccountStatusScaffold(context, s, auth, accountBoundary);
      },
    );
  }

  Widget _buildEmailOtpScaffold(
    BuildContext context,
    AppLocalizations s,
    AuthenticationController auth,
  ) {
    final working = auth.working;
    final signingOut = auth.signingOut;
    final remoteNotice = mapAuthNoticeText(s, auth);
    final isRemoteError = auth.notice == AuthenticationNotice.failed;
    final hasCodeError =
        _localCodeError != null ||
        (isRemoteError &&
            (auth.failureReason == AuthFailureReason.invalidCode ||
                auth.failureReason == AuthFailureReason.codeExpired));
    final displayMessage = _localCodeError ?? remoteNotice;
    final displayIsError = _localCodeError != null || isRemoteError;
    final destinationEmail = auth.email;

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !signingOut) {
          unawaited(_goBack());
        }
      },
      child: SnaparaScaffold(
        header: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
              child: SnaparaTopBar(
                leading: SnaparaIconButton(
                  label: s.showcaseBack,
                  icon: Icons.arrow_back_ios_new_rounded,
                  onPressed: signingOut ? null : _goBack,
                ),
                title: s.verifyEmailHeading,
                centerTitle: true,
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
          const Center(child: SnaparaBrandMark(size: 52, framedOnDark: true)),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(
            s.verifyYourEmailCardTitle,
            page: true,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Text(
            s.authVerifySubtitle,
            textAlign: TextAlign.center,
            style: context.secondaryText,
          ),
          if (destinationEmail != null && destinationEmail.isNotEmpty) ...[
            const SizedBox(height: SnaparaSpace.xs),
            Text(
              destinationEmail,
              textAlign: TextAlign.center,
              style: context.readingText.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: SnaparaSpace.xl),
          AuthCardSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaOtpField(
                  controller: _codeController,
                  label: s.authOtpLabel,
                  enabled: !working,
                  hasError: hasCodeError,
                  onChanged: (_) {
                    if (_localCodeError != null) {
                      setState(() => _localCodeError = null);
                    }
                    if (auth.notice != AuthenticationNotice.none) {
                      auth.clearNotice();
                    }
                  },
                  onCompleted: (_) => _verify(),
                ),
                if (working) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                ],
                if (displayMessage != null) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  AuthInlineBanner(
                    message: displayMessage,
                    isError: displayIsError,
                    isSuccess:
                        !displayIsError &&
                        auth.notice == AuthenticationNotice.verificationSent,
                  ),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaAction(
                  label: s.authVerifyAction,
                  onPressed: working ? null : _verify,
                ),
                const SizedBox(height: SnaparaSpace.sm + 2),
                SnaparaAction(
                  label: auth.resendCooldownSecondsRemaining > 0
                      ? s.authResendCodeCooldown(
                          auth.resendCooldownSecondsRemaining,
                        )
                      : s.authResendCode,
                  kind: SnaparaActionStyle.secondary,
                  outlined: true,
                  onPressed:
                      (working || auth.resendCooldownSecondsRemaining > 0)
                      ? null
                      : auth.resendVerification,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Center(
                  child: AuthLinkButton(
                    label: s.authEditEmailAction,
                    onTap: signingOut ? null : _editEmail,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          Text(
            s.verifySpamHint,
            textAlign: TextAlign.center,
            style: context.metadata,
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildAccountStatusScaffold(
    BuildContext context,
    AppLocalizations s,
    AuthenticationController auth,
    AccountBoundaryController accountBoundary,
  ) {
    final working = auth.working;
    final (String title, String message, VoidCallback? retry) =
        switch ((auth.stage, accountBoundary.stage)) {
          (AuthenticationStage.unavailable, _) => (
            s.authAccountUnavailable,
            s.authUnavailable,
            auth.refresh,
          ),
          (AuthenticationStage.verified, AccountBoundaryStage.blocked) => (
            s.authAccountBlockedTitle,
            switch (accountBoundary.summary?.status) {
              AccountStatus.suspended => s.authAccountSuspended,
              AccountStatus.deletionPending => s.authAccountDeletionPending,
              _ => s.authAccountUnprovisioned,
            },
            accountBoundary.retry,
          ),
          (AuthenticationStage.verified, _) => (
            s.authAccountBlockedTitle,
            s.authAccountUnavailable,
            accountBoundary.retry,
          ),
          (_, _) => (s.authChecking, s.authChecking, null),
        };

    return SnaparaScaffold(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaSpace.xl),
          const Center(child: SnaparaBrandMark(size: 52, framedOnDark: true)),
          const SizedBox(height: SnaparaSpace.xl),
          AuthCardSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaHeading(title, page: true, textAlign: TextAlign.center),
                const SizedBox(height: SnaparaSpace.md),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: context.readingText,
                ),
                if (working) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                if (retry != null)
                  SnaparaAction(
                    label: s.labRetry,
                    onPressed: working ? null : retry,
                  ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaAction(
                  label: s.authSignOut,
                  kind: SnaparaActionStyle.plain,
                  onPressed: auth.signingOut ? null : auth.signOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
