import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 05 — Snapara 2.0 Email Verification.
///
/// Centered lime-bordered mail badge, headline + email subcopy, 6-slot code
/// entry row, countdown/resend line, fail-closed `Verify email` CTA,
/// `Change email address`, and compact spam note.
class V2EmailVerificationScreen extends StatefulWidget {
  const V2EmailVerificationScreen({
    this.controller,
    this.email,
    this.onVerified,
    this.resendCountdownLabel = '0:42',
    super.key,
  });

  final AuthenticationController? controller;
  final String? email;
  final VoidCallback? onVerified;
  final String resendCountdownLabel;

  @override
  State<V2EmailVerificationScreen> createState() =>
      _V2EmailVerificationScreenState();
}

class _V2EmailVerificationScreenState extends State<V2EmailVerificationScreen> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  String? _validationError;

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.createAccount);
    }
  }

  void _verify() {
    final s = AppLocalizations.of(context);
    final code = _codeController.text.trim();
    if (code.length < 6) {
      setState(() => _validationError = s.v2VerifyEmailIncompleteError);
      return;
    }
    setState(() => _validationError = null);
    if (widget.onVerified != null) {
      widget.onVerified!();
    } else {
      context.go(SnaparaV2Routes.personalization);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final targetEmail =
        widget.email ?? widget.controller?.email ?? s.v2CreateAccountEmailHint;
    final code = _codeController.text;

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(onBack: () => _handleBack(context)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.xl),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.obsidian,
                shape: BoxShape.circle,
                border: Border.all(color: SnaparaV2Colors.lime, width: 1.2),
              ),
              child: const Icon(
                Icons.mail_outline_rounded,
                color: SnaparaV2Colors.lime,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          Text(
            s.v2VerifyEmailTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2VerifyEmailSubtitle(targetEmail),
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          GestureDetector(
            onTap: () => _focusNode.requestFocus(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 6; i++)
                  _CodeSlotBox(
                    filled: i < code.length,
                    active: i == code.length.clamp(0, 5),
                  ),
              ],
            ),
          ),
          // Backing text input for keyboard & accessibility entry.
          SizedBox(
            height: 1,
            child: Opacity(
              opacity: 0.01,
              child: TextField(
                controller: _codeController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(counterText: ''),
                onChanged: (_) => setState(() => _validationError = null),
                onSubmitted: (_) => _verify(),
              ),
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: SnaparaV2Space.sm),
            Text(
              _validationError!,
              style: const TextStyle(
                color: SnaparaV2Colors.error,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: SnaparaV2Space.lg),
          Center(
            child: TextButton(
              onPressed: widget.controller?.resendVerification,
              style: TextButton.styleFrom(
                foregroundColor: SnaparaV2Colors.textMuted,
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(
                s.v2VerifyEmailResendIn(widget.resendCountdownLabel),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2PrimaryButton(
            label: s.v2VerifyEmailSubmit,
            onPressed: _verify,
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          TextButton(
            onPressed: () => _handleBack(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 42),
              foregroundColor: SnaparaV2Colors.textPrimary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2VerifyEmailChangeAction),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2VerifyEmailLinkNote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ],
      ),
      bottomBar: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: SnaparaV2Colors.textMuted,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              s.v2VerifyEmailSpamNote,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: SnaparaV2Colors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeSlotBox extends StatelessWidget {
  const _CodeSlotBox({
    required this.filled,
    required this.active,
  });

  final bool filled;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 50,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: SnaparaV2Colors.surfaceElevated,
        borderRadius: SnaparaV2Radius.control,
        border: Border.all(
          color: active ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
          width: active ? 1.4 : 1,
        ),
      ),
      child: filled
          ? Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: SnaparaV2Colors.textPrimary,
                shape: BoxShape.circle,
              ),
            )
          : active
          ? Container(
              width: 1.5,
              height: 18,
              color: SnaparaV2Colors.lime,
            )
          : null,
    );
  }
}
