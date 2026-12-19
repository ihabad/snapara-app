import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/domain/account_boundary.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../domain/studio_models.dart';
import 'vault_backup_controller.dart';

Future<void> runAccountDeletionFlow(
  BuildContext context, {
  required AuthenticationController auth,
  required VaultBackupController backup,
  VoidCallback? onVaultDataChanged,
}) async {
  final s = AppLocalizations.of(context);
  final confirmed = await confirmSnaparaAction(
    context,
    title: '${s.deleteAccountAction}\n\n${s.deleteAccountDescription}',
    confirm: s.deleteAction,
    cancel: s.cancelAction,
  );
  if (!confirmed || !context.mounted) return;

  final onlineVerified = auth.stage == AuthenticationStage.verified;
  var outcome = await backup.requestAccountDeletion(
    onlineVerified: onlineVerified,
  );
  if (outcome == null || !context.mounted) return;

  if (outcome.status == AccountDeletionStatus.requiresOnlineReauth &&
      onlineVerified) {
    if (auth.supportsPasswordReauth) {
      final reauthenticated = await _promptPasswordReauth(context, auth: auth);
      if (!reauthenticated || !context.mounted) return;
      outcome = await backup.requestAccountDeletion(onlineVerified: true);
      if (outcome == null || !context.mounted) return;
    } else {
      final shouldSignOut = await showAdaptiveDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog.adaptive(
          title: Text(s.deleteAccountAction),
          content: Text(s.deleteAccountOAuthReauthGuidance),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancelAction),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.authSignOut),
            ),
          ],
        ),
      );
      if (shouldSignOut == true && context.mounted) {
        await auth.signOut();
      }
      return;
    }
  }

  if (outcome.localVaultErased && context.mounted) {
    onVaultDataChanged?.call();
  }

  final message = switch (outcome.status) {
    AccountDeletionStatus.deletedAll => s.deleteAccountAllDone,
    AccountDeletionStatus.requiresOnlineReauth => s.deleteAccountReauthRequired,
    AccountDeletionStatus.failedPreservedLocal =>
      s.deleteAccountRemoteFailedLocalPreserved,
    AccountDeletionStatus.deletedLocalOnlyBackendPending =>
      s.deleteAccountLocalDoneBackendPending,
  };

  await showAdaptiveDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog.adaptive(
      title: Text(s.deleteAccountAction),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(s.showcaseDone),
        ),
      ],
    ),
  );
  if (outcome.status == AccountDeletionStatus.deletedAll && context.mounted) {
    await auth.signOut();
  }
}

Future<bool> _promptPasswordReauth(
  BuildContext context, {
  required AuthenticationController auth,
}) async {
  final result = await showAdaptiveDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _PasswordReauthDialog(auth: auth),
  );
  return result == true;
}

class _PasswordReauthDialog extends StatefulWidget {
  const _PasswordReauthDialog({required this.auth});

  final AuthenticationController auth;

  @override
  State<_PasswordReauthDialog> createState() => _PasswordReauthDialogState();
}

class _PasswordReauthDialogState extends State<_PasswordReauthDialog> {
  final _passwordController = TextEditingController();
  bool _obscured = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = AppLocalizations.of(context);
    final password = _passwordController.text;
    if (password.isEmpty || _submitting) {
      setState(() => _errorText = s.authPasswordRequired);
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final ok = await widget.auth.reauthenticateWithPassword(password);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      return;
    }
    final reason = widget.auth.failureReason;
    final error = switch (reason) {
      AuthFailureReason.invalidCredentials => s.authInvalidCredentials,
      AuthFailureReason.network => s.deleteAccountReauthRequired,
      _ => s.deleteAccountRemoteFailedLocalPreserved,
    };
    setState(() {
      _submitting = false;
      _errorText = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AlertDialog.adaptive(
      title: Text(s.deleteAccountReauthPromptTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.deleteAccountReauthPromptBody),
          const SizedBox(height: SnaparaSpace.md),
          TextField(
            controller: _passwordController,
            obscureText: _obscured,
            autofillHints: const [AutofillHints.password],
            enabled: !_submitting,
            decoration: InputDecoration(
              labelText: s.authPassword,
              errorText: _errorText,
              suffixIcon: IconButton(
                tooltip: _obscured
                    ? s.showcaseShowPassword
                    : s.showcaseHidePassword,
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(SnaparaSpace.minTarget),
                ),
                onPressed: () => setState(() => _obscured = !_obscured),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            minimumSize: const Size(SnaparaSpace.minTarget, SnaparaSpace.minTarget),
          ),
          child: Text(s.cancelAction),
        ),
        TextButton(
          onPressed: _submitting ? null : _submit,
          style: TextButton.styleFrom(
            minimumSize: const Size(SnaparaSpace.minTarget, SnaparaSpace.minTarget),
          ),
          child: Text(s.deleteAction),
        ),
      ],
    );
  }
}
