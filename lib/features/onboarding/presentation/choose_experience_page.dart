import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/domain/workspace_section.dart';

/// Screen 12 — Choose Your Experience.
/// Lets the user choose between Avatar and Live Preview framing modes and
/// persists the non-sensitive choice locally before Camera Privacy Consent.
class ChooseExperiencePage extends StatefulWidget {
  const ChooseExperiencePage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  State<ChooseExperiencePage> createState() => _ChooseExperiencePageState();
}

class _ChooseExperiencePageState extends State<ChooseExperiencePage> {
  late MirrorExperienceMode _selected = widget.preferences.mirrorExperienceMode;

  void _continue() {
    unawaited(widget.preferences.setMirrorExperienceMode(_selected));
    context.push('/onboarding/camera-consent');
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaTab.home.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return SnaparaScaffold(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
            child: SnaparaTopBar(
              leading: SnaparaIconButton(
                label: s.showcaseBack,
                icon: Icons.arrow_back_ios_new_rounded,
                onPressed: _back,
              ),
              trailing: const SizedBox(width: SnaparaSpace.minTarget),
            ),
          ),
          const SnaparaDivider(),
        ],
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaSpace.md),
          const Center(child: SnaparaBrandMark(size: 48, framedOnDark: true)),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaHeading(
            s.onboardingExperienceTitle,
            page: true,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Text(
            s.onboardingExperienceSubtitle,
            textAlign: TextAlign.center,
            style: context.secondaryText,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          _ExperienceChoiceCard(
            icon: Icons.accessibility_new_rounded,
            title: s.onboardingExperienceAvatarTitle,
            body: s.onboardingExperienceAvatarBody,
            selected: _selected == MirrorExperienceMode.avatar,
            onTap: () =>
                setState(() => _selected = MirrorExperienceMode.avatar),
          ),
          const SizedBox(height: SnaparaSpace.md),
          _ExperienceChoiceCard(
            icon: Icons.center_focus_strong_outlined,
            title: s.onboardingExperienceLiveTitle,
            body: s.onboardingExperienceLiveBody,
            selected: _selected == MirrorExperienceMode.livePreview,
            onTap: () =>
                setState(() => _selected = MirrorExperienceMode.livePreview),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaAction(
            label: s.onboardingContinueAction,
            onPressed: _continue,
          ),
        ],
      ),
    );
  }
}

class _ExperienceChoiceCard extends StatelessWidget {
  const _ExperienceChoiceCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: palette.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.card,
          side: BorderSide(
            color: selected ? context.accentInk : context.hairlineColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.xl),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerHigh,
                    borderRadius: SnaparaShape.control,
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? context.accentInk : palette.onSurface,
                  ),
                ),
                const SizedBox(width: SnaparaSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.cardTitle),
                      const SizedBox(height: SnaparaSpace.xs),
                      Text(body, style: context.secondaryText),
                    ],
                  ),
                ),
                const SizedBox(width: SnaparaSpace.sm),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: selected ? context.accentInk : palette.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
