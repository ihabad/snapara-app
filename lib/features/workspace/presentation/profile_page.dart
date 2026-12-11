import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
import '../../reports/domain/studio_models.dart';
import '../../reports/presentation/vault_backup_controller.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import 'localized_domain_labels.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.auth,
    required this.accountBoundary,
    required this.preferences,
    this.backup,
    this.onVaultDataChanged,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;
  final PreferencesController preferences;
  final VaultBackupController? backup;
  final VoidCallback? onVaultDataChanged;

  String _faceMaskLabel(AppLocalizations s, FacePrivacyMode mode) =>
      switch (mode) {
        FacePrivacyMode.none => s.reportsFaceMaskShortNone,
        FacePrivacyMode.blur => s.reportsFaceMaskShortBlur,
        FacePrivacyMode.pixelate => s.reportsFaceMaskShortPixelate,
        FacePrivacyMode.mask => s.reportsFaceMaskShortMask,
      };

  String _languageName(AppLocalizations s, Locale? locale) {
    if (locale == null) return s.themeSystem;
    if (locale.languageCode == 'pt') return 'Português (Brasil)';
    return switch (locale.languageCode) {
      'es' => 'Español',
      'th' => 'ไทย',
      'id' => 'Bahasa Indonesia',
      'vi' => 'Tiếng Việt',
      _ => 'English',
    };
  }

  Future<void> _openPlanSheet(BuildContext context, bool isPro) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.showcaseSubscription,
      closeLabel: s.showcaseClose,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlanSummaryLine(
            title: s.planFreeSummary,
            subtitle: s.profileTierFreeBenefits,
            active: !isPro,
          ),
          const SizedBox(height: SnaparaSpace.md),
          _PlanSummaryLine(
            title: s.planProSummary,
            subtitle: s.profileTierProBenefits,
            active: isPro,
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaStatus(
            s.backupIncludedFreePro,
            icon: Icons.verified_user_outlined,
          ),
        ],
      ),
    );
  }

  Future<void> _openUnitsSheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.unitsSectionTitle,
      closeLabel: s.showcaseClose,
      builder: (_) => ListenableBuilder(
        listenable: preferences,
        builder: (sheetCtx, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.weightUnitLabel, style: sheetCtx.secondaryText),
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
            Text(s.lengthUnitLabel, style: sheetCtx.secondaryText),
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
          ],
        ),
      ),
    );
  }

  Future<void> _openFaceProtectionSheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.facePrivacyTitle,
      closeLabel: s.showcaseClose,
      builder: (_) => ListenableBuilder(
        listenable: preferences,
        builder: (sheetCtx, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.profileFaceMaskDefaultLabel, style: sheetCtx.secondaryText),
            const SizedBox(height: SnaparaSpace.xs),
            SnaparaSegments<FacePrivacyMode>(
              choices: {
                FacePrivacyMode.none: s.reportsFaceMaskShortNone,
                FacePrivacyMode.blur: s.reportsFaceMaskShortBlur,
                FacePrivacyMode.pixelate: s.reportsFaceMaskShortPixelate,
                FacePrivacyMode.mask: s.reportsFaceMaskShortMask,
              },
              value: preferences.facePrivacyMode,
              onChanged: (mode) => preferences.setExportPrivacyDefaults(
                facePrivacyMode: mode,
                hideIdentityOnExport: preferences.hideIdentityOnExport,
                hideDatesOnExport: preferences.hideDatesOnExport,
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaSwitchRow(
              label: s.hideIdentityExportLabel,
              value: preferences.hideIdentityOnExport,
              onChanged: (v) => preferences.setExportPrivacyDefaults(
                facePrivacyMode: preferences.facePrivacyMode,
                hideIdentityOnExport: v,
                hideDatesOnExport: preferences.hideDatesOnExport,
              ),
            ),
            SnaparaSwitchRow(
              label: s.hideDatesExportLabel,
              value: preferences.hideDatesOnExport,
              onChanged: (v) => preferences.setExportPrivacyDefaults(
                facePrivacyMode: preferences.facePrivacyMode,
                hideIdentityOnExport: preferences.hideIdentityOnExport,
                hideDatesOnExport: v,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eraseLocalVault(BuildContext context) async {
    final vault = backup;
    if (vault == null) return;
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: s.eraseLocalVaultConfirm,
      confirm: s.eraseLocalVaultAction,
      cancel: s.cancelAction,
    );
    if (!ok || !context.mounted) return;
    final erased = await vault.eraseLocalVault();
    if (erased && context.mounted) {
      onVaultDataChanged?.call();
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final vault = backup;
    if (vault == null) return;
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: '${s.deleteAccountAction}\n\n${s.deleteAccountDescription}',
      confirm: s.deleteAction,
      cancel: s.cancelAction,
    );
    if (!ok || !context.mounted) return;
    final outcome = await vault.requestAccountDeletion(
      onlineVerified: auth.stage == AuthenticationStage.verified,
    );
    if (outcome == null || !context.mounted) return;
    final message = outcome.status == AccountDeletionStatus.requiresOnlineReauth
        ? s.deleteAccountReauthRequired
        : s.deleteAccountLocalDoneBackendPending;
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
    if (outcome.localVaultErased && context.mounted) {
      onVaultDataChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([
        auth,
        accountBoundary,
        preferences,
        ?backup,
      ]),
      builder: (context, _) {
        final summary = accountBoundary.summary;
        final isPro = summary?.plan == PlanTier.pro;
        final email = auth.email;
        final lastBackup = preferences.lastBackupAt;
        final backupSubtitle = lastBackup == null
            ? s.captureEncryptedBadge
            : '${s.captureEncryptedBadge} · ${DateFormat.yMMMd(locale).format(lastBackup.toLocal())}';
        final unitsSubtitle =
            '${DomainLabels.weightUnitName(preferences.weightUnit)}, ${DomainLabels.lengthUnitName(preferences.lengthUnit)}';
        final dangerColor = context.palette.error;
        final vaultBusy = backup?.busy ?? false;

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
                trailing: IconButton(
                  tooltip: s.privacyTransparencyTitle,
                  icon: const Icon(Icons.shield_outlined, size: 20),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(SnaparaSpace.minTarget),
                  ),
                  onPressed: () => context.push('/profile/privacy'),
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final pill = _TierStatusPill(
                    label: isPro ? s.planProSummary : s.planFreeSummary,
                    activePro: isPro,
                    onTap: () => _openPlanSheet(context, isPro),
                  );
                  if (context.expandedText || constraints.maxWidth < 330) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SnaparaHeading(s.showcaseProfile, page: true),
                        const SizedBox(height: SnaparaSpace.xs),
                        pill,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SnaparaHeading(s.showcaseProfile, page: true),
                      ),
                      const SizedBox(width: SnaparaSpace.sm),
                      Flexible(child: pill),
                    ],
                  );
                },
              ),
              const SizedBox(height: SnaparaSpace.xs),
              InkWell(
                onTap: () => _openPlanSheet(context, isPro),
                borderRadius: SnaparaShape.media,
                splashFactory: NoSplash.splashFactory,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: SnaparaSpace.minTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isPro ? s.planFreeSummary : s.planProSummary,
                                style: context.secondaryText.copyWith(
                                  color: context.palette.onSurfaceVariant,
                                ),
                              ),
                              if (email != null) ...[
                                const SizedBox(height: 2),
                                Text(email, style: context.metadata),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: SnaparaSpace.sm),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: context.palette.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (summary != null && !summary.remoteVerified) ...[
                const SizedBox(height: SnaparaSpace.xs),
                SnaparaStatus(
                  s.planSyncPending,
                  icon: Icons.info_outline_rounded,
                ),
              ],
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        SnaparaSpace.lg,
                        SnaparaSpace.md,
                        SnaparaSpace.lg,
                        SnaparaSpace.xs,
                      ),
                      child: Text(
                        s.profileAppearancePreferences,
                        style: context.metadata.copyWith(
                          color: context.palette.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SnaparaSpace.lg,
                        vertical: SnaparaSpace.sm,
                      ),
                      child: _InlineThemeRow(
                        label: s.themeTitle,
                        value: preferences.themeMode,
                        choices: {
                          ThemeMode.system: s.themeSystem,
                          ThemeMode.dark: s.themeDark,
                          ThemeMode.light: s.themeLight,
                        },
                        onChanged: preferences.setThemeMode,
                      ),
                    ),
                    const SnaparaDivider(indent: SnaparaSpace.lg),
                    _ProfileNavRow(
                      title: s.showcaseLanguage,
                      trailingValue: _languageName(s, preferences.locale),
                      onTap: () =>
                          showSnaparaLanguageSheet(context, preferences),
                    ),
                    const SnaparaDivider(indent: SnaparaSpace.lg),
                    _ProfileNavRow(
                      title: s.unitsSectionTitle,
                      subtitle: unitsSubtitle,
                      onTap: () => _openUnitsSheet(context),
                    ),
                    const SnaparaDivider(indent: SnaparaSpace.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SnaparaSpace.lg,
                      ),
                      child: SnaparaSwitchRow(
                        label: s.hideWeightTrackingLabel,
                        value: preferences.hideWeightTracking,
                        onChanged: preferences.setHideWeightTracking,
                      ),
                    ),
                    const SnaparaDivider(indent: SnaparaSpace.lg),
                    _ProfileNavRow(
                      title: s.profileFaceMaskDefaultLabel,
                      trailingValue: _faceMaskLabel(
                        s,
                        preferences.facePrivacyMode,
                      ),
                      onTap: () => _openFaceProtectionSheet(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        SnaparaSpace.lg,
                        SnaparaSpace.md,
                        SnaparaSpace.lg,
                        SnaparaSpace.xs,
                      ),
                      child: Text(
                        s.profilePrivacySecurity,
                        style: context.metadata.copyWith(
                          color: context.palette.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _ProfileNavRow(
                      title: s.privacyTransparencyTitle,
                      onTap: () => context.push('/profile/privacy'),
                    ),
                    if (backup != null) ...[
                      const SnaparaDivider(indent: SnaparaSpace.lg),
                      _ProfileNavRow(
                        title: s.showcaseBackup,
                        subtitle: backupSubtitle,
                        onTap: () => context.push('/profile/storage-backup'),
                      ),
                    ],
                    const SnaparaDivider(indent: SnaparaSpace.lg),
                    _ProfileNavRow(
                      title: s.facePrivacyTitle,
                      onTap: () => _openFaceProtectionSheet(context),
                    ),
                  ],
                ),
              ),
              if (backup != null) ...[
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaSurface(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          SnaparaSpace.lg,
                          SnaparaSpace.md,
                          SnaparaSpace.lg,
                          SnaparaSpace.xs,
                        ),
                        child: Text(
                          s.profileDataAccount,
                          style: context.metadata.copyWith(
                            color: context.palette.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _ProfileNavRow(
                        title: s.eraseLocalVaultAction,
                        subtitle: s.profileEraseSubtitle,
                        titleColor: dangerColor,
                        subtitleColor: dangerColor.withValues(alpha: 0.85),
                        showChevron: false,
                        onTap: vaultBusy
                            ? null
                            : () => _eraseLocalVault(context),
                      ),
                      const SnaparaDivider(indent: SnaparaSpace.lg),
                      _ProfileNavRow(
                        title: s.deleteAccountAction,
                        subtitle: s.profileDeleteSubtitle,
                        titleColor: dangerColor,
                        subtitleColor: dangerColor.withValues(alpha: 0.85),
                        showChevron: false,
                        onTap: vaultBusy
                            ? null
                            : () => _deleteAccount(context),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaStatus(
                s.privacyGuaranteeBody,
                icon: Icons.lock_outline_rounded,
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaAction(
                label: s.authSignOut,
                kind: SnaparaActionStyle.secondary,
                outlined: true,
                onPressed: auth.working ? null : auth.signOut,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TierStatusPill extends StatelessWidget {
  const _TierStatusPill({
    required this.label,
    required this.activePro,
    required this.onTap,
  });

  final String label;
  final bool activePro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = activePro
        ? context.palette.primary
        : context.palette.surfaceContainerHigh;
    final foreground = activePro
        ? context.palette.onPrimary
        : context.accentInk;
    return Material(
      color: background,
      shape: StadiumBorder(
        side: BorderSide(color: context.accentInk, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SnaparaSpace.minTarget,
            minWidth: SnaparaSpace.minTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.md,
              vertical: 6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: context.metadata.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineThemeRow extends StatelessWidget {
  const _InlineThemeRow({
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String label;
  final ThemeMode value;
  final Map<ThemeMode, String> choices;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (context.expandedText || constraints.maxWidth < 310) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: context.readingText),
            const SizedBox(height: SnaparaSpace.xs),
            SnaparaSegments<ThemeMode>(
              choices: choices,
              value: value,
              onChanged: onChanged,
            ),
          ],
        );
      }
      return Row(
        children: [
          Flexible(
            flex: 2,
            child: Text(label, style: context.readingText),
          ),
          const SizedBox(width: SnaparaSpace.sm),
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: context.palette.surfaceContainerHigh,
                borderRadius: SnaparaShape.control,
              ),
              child: Row(
                children: [
                  for (final entry in choices.entries)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: value == entry.key,
                        child: Material(
                          color: value == entry.key
                              ? context.palette.surfaceContainerLowest
                              : Colors.transparent,
                          borderRadius: SnaparaShape.media,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => onChanged(entry.key),
                            splashFactory: NoSplash.splashFactory,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: SnaparaSpace.minTarget,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    entry.value,
                                    textAlign: TextAlign.center,
                                    style: context.secondaryText.copyWith(
                                      color: value == entry.key
                                          ? context.palette.onSurface
                                          : context.palette.onSurfaceVariant,
                                      fontWeight: value == entry.key
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _ProfileNavRow extends StatelessWidget {
  const _ProfileNavRow({
    required this.title,
    this.subtitle,
    this.trailingValue,
    this.titleColor,
    this.subtitleColor,
    this.showChevron = true,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? trailingValue;
  final Color? titleColor;
  final Color? subtitleColor;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    splashFactory: NoSplash.splashFactory,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaSpace.lg,
          vertical: SnaparaSpace.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.readingText.copyWith(color: titleColor),
                  ),
                  if (subtitle case final text?) ...[
                    const SizedBox(height: 2),
                    Text(
                      text,
                      style: context.secondaryText.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingValue case final val?) ...[
              const SizedBox(width: SnaparaSpace.sm),
              Flexible(
                child: Text(
                  val,
                  textAlign: TextAlign.end,
                  style: context.secondaryText,
                ),
              ),
            ],
            if (showChevron && onTap != null) ...[
              const SizedBox(width: SnaparaSpace.xs),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: context.palette.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _PlanSummaryLine extends StatelessWidget {
  const _PlanSummaryLine({
    required this.title,
    required this.subtitle,
    required this.active,
  });

  final String title;
  final String subtitle;
  final bool active;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(top: 2),
        child: Icon(
          active
              ? Icons.check_circle_rounded
              : Icons.workspace_premium_outlined,
          size: 16,
          color: active
              ? context.accentInk
              : context.palette.onSurfaceVariant,
        ),
      ),
      const SizedBox(width: SnaparaSpace.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.secondaryText.copyWith(
                color: context.palette.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: context.metadata),
          ],
        ),
      ),
    ],
  );
}
