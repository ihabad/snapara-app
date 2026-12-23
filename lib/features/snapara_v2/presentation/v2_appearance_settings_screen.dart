import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 64: Appearance Settings.
class V2AppearanceSettingsScreen extends StatefulWidget {
  const V2AppearanceSettingsScreen({super.key});

  @override
  State<V2AppearanceSettingsScreen> createState() =>
      _V2AppearanceSettingsScreenState();
}

class _V2AppearanceSettingsScreenState
    extends State<V2AppearanceSettingsScreen> {
  String _theme = 'dark';
  String _accentIntensity = 'balanced';
  bool _reduceTransparency = false;
  bool _showDateCaptions = true;
  bool _filmClosingFrame = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    final accentColor = switch (_accentIntensity) {
      'subtle' => SnaparaV2Colors.lime.withValues(alpha: 0.72),
      'bold' => SnaparaV2Colors.lime,
      _ => SnaparaV2Colors.limeSoft,
    };

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.privacySettings);
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: SnaparaV2Colors.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(color: SnaparaV2Colors.hairline),
                          ),
                          child: const Icon(
                            Icons.chevron_left,
                            color: SnaparaV2Colors.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.v2AppearanceTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.v2AppearanceThemeLabel,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ThemeOptionCard(
                          label: s.v2AppearanceThemeDark,
                          selected: _theme == 'dark',
                          isSystem: false,
                          onTap: () => setState(() => _theme = 'dark'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ThemeOptionCard(
                          label: s.v2AppearanceThemeSystem,
                          selected: _theme == 'system',
                          isSystem: true,
                          onTap: () => setState(() => _theme = 'system'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.v2AppearanceAccentLabel,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _AccentPill(
                                label: s.v2AppearanceAccentSubtle,
                                selected: _accentIntensity == 'subtle',
                                onTap: () =>
                                    setState(() => _accentIntensity = 'subtle'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _AccentPill(
                                label: s.v2AppearanceAccentBalanced,
                                selected: _accentIntensity == 'balanced',
                                onTap: () => setState(
                                  () => _accentIntensity = 'balanced',
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _AccentPill(
                                label: s.v2AppearanceAccentBold,
                                selected: _accentIntensity == 'bold',
                                onTap: () =>
                                    setState(() => _accentIntensity = 'bold'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        _AppearanceToggleRow(
                          label: s.v2AppearanceReduceTransparency,
                          value: _reduceTransparency,
                          onChanged: (v) =>
                              setState(() => _reduceTransparency = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _AppearanceToggleRow(
                          label: s.v2AppearanceShowDateCaptions,
                          value: _showDateCaptions,
                          onChanged: (v) =>
                              setState(() => _showDateCaptions = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _AppearanceToggleRow(
                          label: s.v2AppearanceFilmClosingFrame,
                          value: _filmClosingFrame,
                          onChanged: (v) =>
                              setState(() => _filmClosingFrame = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.v2AppearancePreviewLabel,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _reduceTransparency
                          ? SnaparaV2Colors.obsidian
                          : SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                SnaparaV2Colors.obsidian,
                                accentColor.withValues(alpha: 0.14),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: SnaparaV2Colors.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2AppearancePreviewTitle,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (_showDateCaptions)
                                    Text(
                                      s.v2AppearancePreviewDate,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: SnaparaV2Colors.lime,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.v2AppearanceIdentityNote,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _Part16BottomNav(),
          ],
        ),
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.label,
    required this.selected,
    required this.isSystem,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isSystem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SnaparaV2Colors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.obsidian,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SnaparaV2Colors.hairline),
              ),
              child: isSystem
                  ? Row(
                      children: [
                        const Expanded(
                          child: ColoredBox(color: SnaparaV2Colors.obsidian),
                        ),
                        Expanded(
                          child: ColoredBox(
                            color: SnaparaV2Colors.textPrimary.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Container(
                        width: 24,
                        height: 4,
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.lime,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: SnaparaV2Colors.lime,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: SnaparaV2Colors.canvas,
                      size: 12,
                    ),
                  )
                else
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentPill extends StatelessWidget {
  const _AccentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.obsidian,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? SnaparaV2Colors.canvas
                : SnaparaV2Colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AppearanceToggleRow extends StatelessWidget {
  const _AppearanceToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: SnaparaV2Colors.lime,
            activeThumbColor: SnaparaV2Colors.textPrimary,
          ),
        ],
      ),
    );
  }
}

class _Part16BottomNav extends StatelessWidget {
  const _Part16BottomNav();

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