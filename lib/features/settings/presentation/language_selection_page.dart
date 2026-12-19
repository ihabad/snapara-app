import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/app_preferences.dart';
import 'preferences_controller.dart';

/// Screen 03 — Choose Your Language.
/// Back button, "Choose Your Language", Follow Device + the exact 10 LTR
/// native-script options, and an explicit Apply button.
class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  Locale? _selectedLocale;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedLocale = widget.preferences.locale;
  }

  bool _isSelected(Locale? candidate) {
    if (candidate == null) return _selectedLocale == null;
    return _selectedLocale?.languageCode == candidate.languageCode;
  }

  void _apply() {
    if (_saving) return;
    _saving = true;
    unawaited(widget.preferences.setLocale(_selectedLocale));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
              child: SnaparaTopBar(
                leading: SnaparaIconButton(
                  label: s.showcaseBack,
                  icon: Icons.arrow_back_ios_new_rounded,
                  onPressed: _saving ? null : _back,
                ),
                title: s.languageChooseTitle,
                centerTitle: true,
                trailing: const SizedBox(width: SnaparaSpace.minTarget),
              ),
            ),
            const SnaparaDivider(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  SnaparaSpace.gutter,
                  SnaparaSpace.lg,
                  SnaparaSpace.gutter,
                  SnaparaSpace.xl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: SnaparaSpace.pageMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SnaparaSurface(
                          padding: EdgeInsets.zero,
                          child: _LanguageOptionRow(
                            title: s.languageFollowDevice,
                            subtitle: s.languageFollowDeviceSubtitle,
                            selected: _isSelected(null),
                            onTap: _saving
                                ? null
                                : () => setState(() => _selectedLocale = null),
                          ),
                        ),
                        const SizedBox(height: SnaparaSpace.lg),
                        SnaparaSurface(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final (index, option)
                                  in AppPreferences.languageOptions.indexed) ...[
                                if (index > 0)
                                  const SnaparaDivider(indent: SnaparaSpace.lg),
                                _LanguageOptionRow(
                                  title: option.nativeName,
                                  selected: _isSelected(option.locale),
                                  onTap: _saving
                                      ? null
                                      : () => setState(
                                          () => _selectedLocale = option.locale,
                                        ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SnaparaDivider(),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                SnaparaSpace.gutter,
                SnaparaSpace.md,
                SnaparaSpace.gutter,
                SnaparaSpace.lg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: SnaparaSpace.pageMaxWidth,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: SnaparaAction(
                      label: s.languageApplyAction,
                      onPressed: _saving ? null : _apply,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionRow extends StatelessWidget {
  const _LanguageOptionRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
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
                        style: context.readingText.copyWith(
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: context.secondaryText),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.md),
                if (selected)
                  Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: context.accentInk,
                  )
                else
                  Icon(
                    Icons.circle_outlined,
                    size: 18,
                    color: palette.outlineVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
