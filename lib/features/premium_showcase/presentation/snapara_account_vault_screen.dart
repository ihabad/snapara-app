import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

/// Data export/management row, offline/sync status indicator, Local Vault Guard
/// toggle, and re-auth OAuth account deletion confirmation modal.
class SnaparaAccountVaultScreen extends StatefulWidget {
  const SnaparaAccountVaultScreen({
    this.isOnline = true,
    super.key,
  });

  final bool isOnline;

  @override
  State<SnaparaAccountVaultScreen> createState() =>
      _SnaparaAccountVaultScreenState();
}

class _SnaparaAccountVaultScreenState extends State<SnaparaAccountVaultScreen> {
  bool _vaultGuardEnabled = true;

  Future<void> _showDeleteAccountModal(BuildContext context) async {
    var reauthConfirmed = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: SnaparaTokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: SnaparaTokens.borderHairline),
          ),
          title: const Text(
            'Re-authenticate to Delete Account',
            style: TextStyle(
              color: SnaparaTokens.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OAuth re-authentication is required before permanently deleting your Snapara account and clearing cloud account metadata.',
                style: TextStyle(
                  color: SnaparaTokens.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: SnaparaTokens.accentLime,
                checkColor: SnaparaTokens.bgPure,
                value: reauthConfirmed,
                onChanged: (v) =>
                    setModalState(() => reauthConfirmed = v ?? false),
                title: const Text(
                  'Confirm recent OAuth sign-in verification',
                  style: TextStyle(
                    color: SnaparaTokens.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: SnaparaTokens.textMuted),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: SnaparaTokens.accentLime,
                foregroundColor: SnaparaTokens.bgPure,
              ),
              onPressed: reauthConfirmed
                  ? () => Navigator.of(dialogContext).pop()
                  : null,
              child: const Text('Confirm Delete'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Account & Vault',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SnaparaGlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync & Connectivity',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Account metadata only • Media stays on device',
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
                Chip(
                  backgroundColor: SnaparaTokens.surfaceBase,
                  side: const BorderSide(color: SnaparaTokens.borderHairline),
                  label: Text(
                    widget.isOnline ? 'Online' : 'Offline Mode',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SnaparaTokens.accentSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Local Vault Guard',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'SQLCipher + libsodium • Device lock protected',
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: _vaultGuardEnabled,
                  activeThumbColor: SnaparaTokens.bgPure,
                  activeTrackColor: SnaparaTokens.accentLime,
                  onChanged: (v) => setState(() => _vaultGuardEnabled = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.download_outlined,
                      color: SnaparaTokens.accentLime,
                    ),
                    title: Text(
                      'Export Encrypted Vault Archive',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'User-controlled local backup & data management',
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ),
                  const Divider(color: SnaparaTokens.borderHairline),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: SnaparaTokens.textMuted,
                    ),
                    title: const Text(
                      'Delete Account',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Requires OAuth re-authentication',
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    onTap: () => _showDeleteAccountModal(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Private vault media and body records remain on-device under SQLCipher/libsodium encryption unless you explicitly export them. Operated by Flashframe Management LLC.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: SnaparaTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
