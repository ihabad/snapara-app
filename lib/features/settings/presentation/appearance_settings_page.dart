import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import 'preferences_controller.dart';

/// Screen 56 (Settings 03) — Appearance (`Light`, `Dark`, `System`) with
/// clean surface preview swatches and active checkmarks.
class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final current = preferences.themeMode;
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
                  title: s.settingsAppearanceRow,
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              Text(s.appearanceSubtitle, style: context.secondaryText),
              const SizedBox(height: SnaparaSpace.lg),
              _AppearanceOptionCard(
                title: s.themeLight,
                description: s.appearanceLightDesc,
                selected: current == ThemeMode.light,
                preview: const _ThemePreviewSwatch(mode: ThemeMode.light),
                onTap: () => preferences.setThemeMode(ThemeMode.light),
              ),
              const SizedBox(height: SnaparaSpace.md),
              _AppearanceOptionCard(
                title: s.themeDark,
                description: s.appearanceDarkDesc,
                selected: current == ThemeMode.dark,
                preview: const _ThemePreviewSwatch(mode: ThemeMode.dark),
                onTap: () => preferences.setThemeMode(ThemeMode.dark),
              ),
              const SizedBox(height: SnaparaSpace.md),
              _AppearanceOptionCard(
                title: s.themeSystem,
                description: s.appearanceSystemDesc,
                selected: current == ThemeMode.system,
                preview: const _ThemePreviewSwatch(mode: ThemeMode.system),
                onTap: () => preferences.setThemeMode(ThemeMode.system),
              ),
            ],
          ),
          dock: const SnaparaTabDock(),
        );
      },
    );
  }
}

class _AppearanceOptionCard extends StatelessWidget {
  const _AppearanceOptionCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: SnaparaSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: SnaparaShape.surface,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Row(
              children: [
                preview,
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
                      const SizedBox(height: 2),
                      Text(description, style: context.secondaryText),
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected
                      ? context.accentInk
                      : context.palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ThemePreviewSwatch extends StatelessWidget {
  const _ThemePreviewSwatch({required this.mode});

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      borderRadius: SnaparaShape.control,
      border: Border.all(color: context.hairlineColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: switch (mode) {
      ThemeMode.light => ColoredBox(
        color: AppTheme.pureWhite,
        child: Align(
          alignment: Alignment.bottomRight,
          child: Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: AppTheme.brandAccent,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
      ThemeMode.dark => ColoredBox(
        color: AppTheme.pureBlack,
        child: Align(
          alignment: Alignment.bottomRight,
          child: Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: AppTheme.brandAccent,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
      ThemeMode.system => const Row(
        children: [
          Expanded(child: ColoredBox(color: AppTheme.pureWhite)),
          Expanded(child: ColoredBox(color: AppTheme.pureBlack)),
        ],
      ),
    },
  );
}
