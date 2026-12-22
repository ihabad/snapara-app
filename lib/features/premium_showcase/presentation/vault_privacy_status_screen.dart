import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import 'snapara_dark_surface.dart';

/// Read-only status model for the Vault & Privacy Status screen.
class VaultPrivacyStatusModel {
  const VaultPrivacyStatusModel({
    required this.encryptionActive,
    required this.vaultLockEnabled,
    required this.deviceCredentialConfigured,
    required this.localMediaCount,
  });

  final bool encryptionActive;
  final bool vaultLockEnabled;
  final bool deviceCredentialConfigured;
  final int localMediaCount;
}

/// Clean Apple-inspired Vault & Privacy Status screen.
class VaultPrivacyStatusScreen extends StatelessWidget {
  const VaultPrivacyStatusScreen({
    required this.status,
    this.onManageLock,
    super.key,
  });

  final VaultPrivacyStatusModel status;
  final VoidCallback? onManageLock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaDarkPalette.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaSpace.pageMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.gutter,
                vertical: SnaparaSpace.lg,
              ),
              children: [
                const Text(
                  'ON-DEVICE PRIVACY',
                  style: TextStyle(
                    color: SnaparaDarkPalette.limeSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.xs),
                const Text(
                  'Vault Status',
                  style: TextStyle(
                    color: SnaparaDarkPalette.inkPrimary,
                    fontSize: 34,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.xl),
                SnaparaGlassPanel(
                  accentBorder: status.encryptionActive,
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: SnaparaDarkPalette.surfaceDeep,
                          borderRadius: SnaparaShape.control,
                          border: Border.all(
                            color: SnaparaDarkPalette.limePrimary.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        child: Icon(
                          status.encryptionActive
                              ? Icons.verified_user_outlined
                              : Icons.gpp_maybe_outlined,
                          color: SnaparaDarkPalette.limePrimary,
                        ),
                      ),
                      const SizedBox(width: SnaparaSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status.encryptionActive
                                  ? 'Local Vault Encrypted'
                                  : 'Vault Attention Needed',
                              style: const TextStyle(
                                color: SnaparaDarkPalette.inkPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${status.localMediaCount} private items stored on device only',
                              style: const TextStyle(
                                color: SnaparaDarkPalette.inkSecondary,
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaGlassPanel(
                  child: Column(
                    children: [
                      _StatusRow(
                        label: 'Vault Unlock on Open',
                        value: status.vaultLockEnabled ? 'Enabled' : 'Off',
                        active: status.vaultLockEnabled,
                      ),
                      const Divider(
                        color: SnaparaDarkPalette.hairline,
                        height: SnaparaSpace.lg,
                      ),
                      _StatusRow(
                        label: 'Device Screen Lock',
                        value: status.deviceCredentialConfigured
                            ? 'Configured'
                            : 'Not set',
                        active: status.deviceCredentialConfigured,
                      ),
                      const Divider(
                        color: SnaparaDarkPalette.hairline,
                        height: SnaparaSpace.lg,
                      ),
                      const _StatusRow(
                        label: 'Cloud Media Upload',
                        value: 'Disabled',
                        active: true,
                      ),
                    ],
                  ),
                ),
                if (onManageLock != null) ...[
                  const SizedBox(height: SnaparaSpace.lg),
                  SizedBox(
                    height: SnaparaSpace.minTarget,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SnaparaDarkPalette.inkPrimary,
                        side: const BorderSide(
                          color: SnaparaDarkPalette.hairline,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: SnaparaShape.control,
                        ),
                      ),
                      onPressed: onManageLock,
                      child: const Text(
                        'Manage vault lock settings',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                const SnaparaComplianceNotice(
                  message:
                      'Private photos, body metrics, and vault records remain in app-private local storage unless you explicitly export them.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    required this.active,
  });

  final String label;
  final String value;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: SnaparaDarkPalette.inkPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: active
                ? SnaparaDarkPalette.limeSoft
                : SnaparaDarkPalette.inkSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
