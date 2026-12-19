import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/domain/account_boundary.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/authentication_controller.dart';
import 'snapara_tab_dock.dart';

/// Screen 59 (Settings 06) — Account & Security.
///
/// Displays single Name (no Full Name required), Email, Edit Name, Change Email
/// verification, Change Password, Connected Sign-In Method (Email/Google/Apple
/// only; never Facebook), and Delete Account link.
class AccountSecurityPage extends StatelessWidget {
  const AccountSecurityPage({
    required this.auth,
    required this.accountBoundary,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;

  String _methodLabel(AppLocalizations s, SignInMethod method) =>
      switch (method) {
        SignInMethod.emailPassword => s.accountMethodEmailPassword,
        SignInMethod.google => s.accountMethodGoogle,
        SignInMethod.apple => s.accountMethodApple,
      };

  Future<void> _openEditNameSheet(BuildContext context, String current) async {
    final s = AppLocalizations.of(context);
    final saved = await showSnaparaSheet<bool>(
      context,
      title: s.accountEditNameAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => _EditNameSheet(
        initialName: current,
        onSave: auth.updateDisplayName,
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.accountNameSavedNotice)));
    }
  }

  Future<void> _openChangeEmailSheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    final sent = await showSnaparaSheet<bool>(
      context,
      title: s.accountChangeEmailAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => _ChangeEmailSheet(
        onSubmit: auth.requestEmailChange,
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.accountEmailVerificationSentNotice)),
      );
    }
  }

  Future<void> _openChangePasswordSheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    final updated = await showSnaparaSheet<bool>(
      context,
      title: s.accountChangePasswordAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => _ChangePasswordSheet(
        onSubmit: auth.changePassword,
      ),
    );
    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.accountPasswordUpdatedNotice)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([auth, accountBoundary]),
      builder: (context, _) {
        final name = auth.displayName ?? accountBoundary.summary?.displayName;
        final email = auth.email ?? '';
        final method = _methodLabel(s, auth.connectedSignInMethod);

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/profile');
                      }
                    },
                  ),
                  title: s.settingsAccountSecurityRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.person_outline_rounded,
                    title: s.accountNameLabel,
                    subtitle: (name == null || name.isEmpty)
                        ? s.accountNameNotSet
                        : name,
                    onTap: () => _openEditNameSheet(context, name ?? ''),
                  ),
                  SnaparaRow(
                    icon: Icons.mail_outline_rounded,
                    title: s.accountEmailLabel,
                    subtitle: email.isEmpty ? s.accountNameNotSet : email,
                    onTap: () => _openChangeEmailSheet(context),
                  ),
                  SnaparaRow(
                    icon: Icons.verified_user_outlined,
                    title: s.accountConnectedMethodLabel,
                    subtitle: method,
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.edit_outlined,
                    title: s.accountEditNameAction,
                    onTap: () => _openEditNameSheet(context, name ?? ''),
                  ),
                  SnaparaRow(
                    icon: Icons.mark_email_read_outlined,
                    title: s.accountChangeEmailAction,
                    onTap: () => _openChangeEmailSheet(context),
                  ),
                  SnaparaRow(
                    icon: Icons.password_rounded,
                    title: s.accountChangePasswordAction,
                    onTap: () => _openChangePasswordSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaAction(
                label: s.deleteAccountPageTitle,
                icon: Icons.delete_forever_outlined,
                kind: SnaparaActionStyle.secondary,
                outlined: true,
                onPressed: () => context.push('/profile/delete-account'),
              ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

class _EditNameSheet extends StatefulWidget {
  const _EditNameSheet({required this.initialName, required this.onSave});

  final String initialName;
  final Future<bool> Function(String name) onSave;

  @override
  State<_EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<_EditNameSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: s.accountNameLabel),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaAction(
          label: s.saveAction,
          onPressed: _saving
              ? null
              : () async {
                  setState(() => _saving = true);
                  final ok = await widget.onSave(_controller.text);
                  if (context.mounted) Navigator.pop(context, ok);
                },
        ),
      ],
    );
  }
}

class _ChangeEmailSheet extends StatefulWidget {
  const _ChangeEmailSheet({required this.onSubmit});

  final Future<bool> Function(String newEmail) onSubmit;

  @override
  State<_ChangeEmailSheet> createState() => _ChangeEmailSheetState();
}

class _ChangeEmailSheetState extends State<_ChangeEmailSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: s.accountNewEmailLabel,
            errorText: _error,
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaAction(
          label: s.accountChangeEmailAction,
          onPressed: _saving
              ? null
              : () async {
                  final email = _controller.text.trim();
                  if (email.isEmpty || !email.contains('@')) {
                    setState(() => _error = s.authEmailRequired);
                    return;
                  }
                  setState(() {
                    _saving = true;
                    _error = null;
                  });
                  final ok = await widget.onSubmit(email);
                  if (!context.mounted) return;
                  if (ok) {
                    Navigator.pop(context, true);
                  } else {
                    setState(() {
                      _saving = false;
                      _error = s.accountActionUnavailableNotice;
                    });
                  }
                },
        ),
      ],
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet({required this.onSubmit});

  final Future<bool> Function({
    required String currentPassword,
    required String newPassword,
  })
  onSubmit;

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _nextCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _nextCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _currentCtrl,
          obscureText: _obscureCurrent,
          decoration: InputDecoration(
            labelText: s.accountCurrentPasswordLabel,
            suffixIcon: IconButton(
              tooltip: _obscureCurrent
                  ? s.showcaseShowPassword
                  : s.showcaseHidePassword,
              icon: Icon(
                _obscureCurrent
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscureCurrent = !_obscureCurrent),
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.md),
        TextField(
          controller: _nextCtrl,
          obscureText: _obscureNext,
          decoration: InputDecoration(
            labelText: s.accountNewPasswordLabel,
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: _obscureNext
                  ? s.showcaseShowPassword
                  : s.showcaseHidePassword,
              icon: Icon(
                _obscureNext
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _obscureNext = !_obscureNext),
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaAction(
          label: s.accountChangePasswordAction,
          onPressed: _saving
              ? null
              : () async {
                  if (_currentCtrl.text.isEmpty) {
                    setState(() => _error = s.authPasswordRequired);
                    return;
                  }
                  if (_nextCtrl.text.length < 8) {
                    setState(() => _error = s.authWeakPassword);
                    return;
                  }
                  setState(() {
                    _saving = true;
                    _error = null;
                  });
                  final ok = await widget.onSubmit(
                    currentPassword: _currentCtrl.text,
                    newPassword: _nextCtrl.text,
                  );
                  if (!context.mounted) return;
                  if (ok) {
                    Navigator.pop(context, true);
                  } else {
                    setState(() {
                      _saving = false;
                      _error = s.accountActionUnavailableNotice;
                    });
                  }
                },
        ),
      ],
    );
  }
}
