import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/domain/account_boundary.dart';
import '../../authentication/presentation/account_boundary_controller.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.auth,
    required this.accountBoundary,
    required this.preferences,
    this.backup,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;
  final PreferencesController preferences;
  final VaultBackupController? backup;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([auth, accountBoundary, preferences]),
      builder: (context, _) {
        final summary = accountBoundary.summary;
        final isPro = summary?.plan == PlanTier.pro;
        final planLabel = isPro ? s.planProSummary : s.planFreeSummary;
        final email = auth.email;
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
                      context.go('/today');
                    }
                  },
                ),
              ),
              SnaparaHeading(s.showcaseProfile, page: true),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.accountSectionTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaGroup(
                rows: [
                  if (email != null)
                    SnaparaRow(
                      icon: Icons.verified_user_outlined,
                      title: email,
                      subtitle: planLabel,
                    )
                  else
                    SnaparaRow(
                      icon: Icons.credit_card_outlined,
                      title: s.showcaseSubscription,
                      subtitle: planLabel,
                    ),
                  SnaparaRow(
                    icon: Icons.workspace_premium_outlined,
                    title: s.planProSummary,
                  ),
                ],
              ),
              if (summary != null && !summary.remoteVerified) ...[
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaStatus(
                  s.planSyncPending,
                  icon: Icons.info_outline_rounded,
                ),
              ],
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.themeTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSegments<ThemeMode>(
                choices: {
                  ThemeMode.system: s.themeSystem,
                  ThemeMode.dark: s.themeDark,
                  ThemeMode.light: s.themeLight,
                },
                value: preferences.themeMode,
                onChanged: preferences.setThemeMode,
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.showcasePreferences),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.language_rounded,
                    title: s.showcaseLanguage,
                    onTap: () => showSnaparaLanguageSheet(context, preferences),
                  ),
                  if (backup != null)
                    SnaparaRow(
                      icon: Icons.backup_outlined,
                      title: s.showcaseBackup,
                      onTap: () => context.push('/profile/storage-backup'),
                    ),
                  SnaparaRow(
                    icon: Icons.shield_outlined,
                    title: s.privacyTransparencyTitle,
                    onTap: () => context.push('/profile/privacy'),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.unitsSectionTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.weightUnitLabel, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.xs),
                    SnaparaSegments<WeightUnit>(
                      choices: const {
                        WeightUnit.kg: 'kg',
                        WeightUnit.lb: 'lb',
                        WeightUnit.stLb: 'st·lb',
                        WeightUnit.lbOz: 'lb·oz',
                      },
                      value: preferences.weightUnit,
                      onChanged: preferences.setWeightUnit,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    Text(s.lengthUnitLabel, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.xs),
                    SnaparaSegments<LengthUnit>(
                      choices: const {
                        LengthUnit.cm: 'cm',
                        LengthUnit.inch: 'in',
                        LengthUnit.ftIn: 'ft·in',
                      },
                      value: preferences.lengthUnit,
                      onChanged: preferences.setLengthUnit,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaSwitchRow(
                      label: s.hideWeightTrackingLabel,
                      value: preferences.hideWeightTracking,
                      onChanged: preferences.setHideWeightTracking,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaStatus(
                s.privacyGuaranteeBody,
                icon: Icons.lock_outline_rounded,
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaAction(
                label: s.authSignOut,
                kind: SnaparaActionStyle.secondary,
                onPressed: auth.working ? null : auth.signOut,
              ),
            ],
          ),
        );
      },
    );
  }
}
