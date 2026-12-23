import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 63: Accessibility Settings.
class V2AccessibilitySettingsScreen extends StatefulWidget {
  const V2AccessibilitySettingsScreen({super.key});

  @override
  State<V2AccessibilitySettingsScreen> createState() =>
      _V2AccessibilitySettingsScreenState();
}

class _V2AccessibilitySettingsScreenState
    extends State<V2AccessibilitySettingsScreen> {
  double _textScale = 1.0;
  bool _reduceMotion = true;
  bool _highContrast = false;
  bool _voiceGuidance = true;
  bool _hapticFeedback = true;
  bool _largerTouchTargets = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.v2AccessibilityTitle,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              s.v2AccessibilitySubtitle,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text(
                              'A',
                              style: TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'A',
                              style: TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: SnaparaV2Colors.lime,
                            inactiveTrackColor: SnaparaV2Colors.hairline,
                            thumbColor: SnaparaV2Colors.textPrimary,
                            overlayColor: SnaparaV2Colors.lime.withValues(
                              alpha: 0.2,
                            ),
                          ),
                          child: Slider(
                            value: _textScale,
                            min: 0.85,
                            max: 1.35,
                            divisions: 5,
                            onChanged: (value) =>
                                setState(() => _textScale = value),
                          ),
                        ),
                        Text(
                          s.v2AccessibilityTextSizeLabel,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2AccessibilityFollowsSystem,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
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
                        _ToggleRow(
                          label: s.v2AccessibilityReduceMotion,
                          value: _reduceMotion,
                          onChanged: (v) => setState(() => _reduceMotion = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _ToggleRow(
                          label: s.v2AccessibilityHighContrast,
                          value: _highContrast,
                          onChanged: (v) => setState(() => _highContrast = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _ToggleRow(
                          label: s.v2AccessibilityVoiceGuidance,
                          value: _voiceGuidance,
                          onChanged: (v) => setState(() => _voiceGuidance = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _ToggleRow(
                          label: s.v2AccessibilityHapticFeedback,
                          value: _hapticFeedback,
                          onChanged: (v) => setState(() => _hapticFeedback = v),
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _ToggleRow(
                          label: s.v2AccessibilityLargerTouchTargets,
                          value: _largerTouchTargets,
                          onChanged: (v) =>
                              setState(() => _largerTouchTargets = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.v2AccessibilityPreviewLabel,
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
                      color: _highContrast
                          ? SnaparaV2Colors.canvas
                          : SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _highContrast
                            ? SnaparaV2Colors.textPrimary
                            : SnaparaV2Colors.hairline,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.v2AccessibilityPreviewText,
                          style: TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 16 * _textScale,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {},
                            style: FilledButton.styleFrom(
                              backgroundColor: SnaparaV2Colors.lime,
                              foregroundColor: SnaparaV2Colors.canvas,
                              padding: EdgeInsets.symmetric(
                                vertical: _largerTouchTargets ? 16 : 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              s.v2AccessibilitySampleButton,
                              style: TextStyle(
                                fontSize: 13 * _textScale,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.bar_chart_outlined,
                        color: SnaparaV2Colors.textMuted,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.v2AccessibilityChartsAltNote,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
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

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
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