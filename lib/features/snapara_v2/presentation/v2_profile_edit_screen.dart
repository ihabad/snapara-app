import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 50 — Snapara 2.0 Profile Edit.
///
/// Header `<`, `SNAPARA` mark, `Profile`, avatar + `Change photo`, `Display
/// name`, `Email`, `Date of birth` (`Used only to confirm 18 plus`),
/// `Preferences` (`Units: Metric`, `Language: English`, `Time zone:
/// Automatic`), lime `Save changes`, `Cancel`, and confirmed 5-tab bottom
/// shell with `Me` active.
class V2ProfileEditScreen extends StatefulWidget {
  const V2ProfileEditScreen({super.key});

  @override
  State<V2ProfileEditScreen> createState() => _V2ProfileEditScreenState();
}

class _V2ProfileEditScreenState extends State<V2ProfileEditScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.meVault);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SnaparaV2CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () => _close(context),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.appTitle.toUpperCase(),
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 9,
                            letterSpacing: 3,
                          ),
                        ),
                        Text(
                          s.v2ProfileTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: SnaparaV2Colors.surfaceElevated,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: SnaparaV2Colors.hairline,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.person_outline_rounded,
                                  color: SnaparaV2Colors.textSecondary,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.v2ProfileChangePhoto,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.limeSoft,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ProfileDisplayName,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Your name',
                            hintStyle: TextStyle(
                              color: SnaparaV2Colors.textMuted,
                            ),
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.authEmail,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _emailController,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: s.v2CreateAccountEmailHint,
                            hintStyle: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                            ),
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: const OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: SnaparaV2Colors.textSecondary,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.v2ProfileDob,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      s.v2ProfileDobHint,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: SnaparaV2Colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ProfilePreferencesHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              _PrefRow(
                                label: s.v2ProfileUnits,
                                value: s.v2ProfileMetric,
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _PrefRow(
                                label: s.v2ProfileLanguage,
                                value: s.v2ProfileEnglish,
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _PrefRow(
                                label: s.v2ProfileTimeZone,
                                value: s.v2ProfileAutomatic,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ProfileSaveChanges,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.subscription),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => _close(context),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2MetadataCancel),
                        ),
                      ],
                    ),
                  ),
                ),
                _ProfileBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: SnaparaV2Colors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 4),
        const Icon(
          Icons.chevron_right_rounded,
          size: 16,
          color: SnaparaV2Colors.textMuted,
        ),
      ],
    );
  }
}

class _ProfileBottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        border: Border(top: BorderSide(color: SnaparaV2Colors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: SnaparaV2Space.sm,
        horizontal: SnaparaV2Space.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in SnaparaV2Tab.values)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tab.icon,
                  size: 20,
                  color: tab == SnaparaV2Tab.me
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.me
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.me
                        ? SnaparaV2Colors.lime
                        : SnaparaV2Colors.textMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
