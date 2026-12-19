import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../reports/presentation/account_deletion_helper.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import 'snapara_tab_dock.dart';

/// Screen 77 (Settings 16) — Delete Account.
///
/// Explicitly outlines impact on account data, local encrypted vault & external
/// `.snaparabak` backups, data retention, and store subscription management,
/// requiring explicit acknowledgement and verification before deletion.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({
    required this.auth,
    required this.backup,
    this.onVaultDataChanged,
    super.key,
  });

  final AuthenticationController auth;
  final VaultBackupController? backup;
  final VoidCallback? onVaultDataChanged;

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  bool _acknowledged = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final vault = widget.backup;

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
                  context.go('/profile/account-security');
                }
              },
            ),
            title: s.deleteAccountPageTitle,
          ),
          _ImpactCard(
            icon: Icons.person_off_outlined,
            title: s.deleteAccountImpactAccountTitle,
            body: s.deleteAccountImpactAccountBody,
          ),
          const SizedBox(height: SnaparaSpace.md),
          _ImpactCard(
            icon: Icons.lock_reset_rounded,
            title: s.deleteAccountImpactVaultTitle,
            body: s.deleteAccountImpactVaultBody,
          ),
          const SizedBox(height: SnaparaSpace.md),
          _ImpactCard(
            icon: Icons.policy_outlined,
            title: s.deleteAccountImpactRetentionTitle,
            body: s.deleteAccountImpactRetentionBody,
          ),
          const SizedBox(height: SnaparaSpace.md),
          _ImpactCard(
            icon: Icons.storefront_outlined,
            title: s.deleteAccountImpactStoreTitle,
            body: s.deleteAccountImpactStoreBody,
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaSurface(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.sm,
              vertical: SnaparaSpace.xs,
            ),
            child: CheckboxListTile(
              value: _acknowledged,
              onChanged: (v) => setState(() => _acknowledged = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                s.deleteAccountAckCheckbox,
                style: context.secondaryText.copyWith(
                  color: context.palette.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaAction(
            label: s.deleteAccountContinueAction,
            icon: Icons.delete_forever_outlined,
            onPressed: (_acknowledged && vault != null && !vault.busy)
                ? () => runAccountDeletionFlow(
                    context,
                    auth: widget.auth,
                    backup: vault,
                    onVaultDataChanged: widget.onVaultDataChanged,
                  )
                : null,
          ),
        ],
      ),
      dock: const SnaparaTabDock(),
    );
  }
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => SnaparaSurface(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: context.palette.error),
        const SizedBox(width: SnaparaSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.readingText.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: SnaparaSpace.xs),
              Text(body, style: context.secondaryText),
            ],
          ),
        ),
      ],
    ),
  );
}
