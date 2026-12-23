import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 61: Units and Language.
class V2UnitsLanguageScreen extends StatefulWidget {
  const V2UnitsLanguageScreen({super.key, this.onLanguageSelected});

  final ValueChanged<String>? onLanguageSelected;

  @override
  State<V2UnitsLanguageScreen> createState() => _V2UnitsLanguageScreenState();
}

class _V2UnitsLanguageScreenState extends State<V2UnitsLanguageScreen> {
  bool _isMetric = true;
  String _selectedLanguage = 'en';

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    final languages = <(String code, String label)>[
      ('en', s.v2LanguageEnglish),
      ('ar', s.v2LanguageArabic),
      ('es', s.v2LanguageSpanish),
      ('fr', s.v2LanguageFrench),
    ];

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
                      _BackCircleButton(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.privacySettings);
                          }
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.v2UnitsLanguageTitle,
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
                  const SizedBox(height: 20),
                  Text(
                    s.v2MeasurementSystemLabel,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentButton(
                            label: s.v2UnitMetric,
                            selected: _isMetric,
                            onTap: () => setState(() => _isMetric = true),
                          ),
                        ),
                        Expanded(
                          child: _SegmentButton(
                            label: s.v2UnitImperial,
                            selected: !_isMetric,
                            onTap: () => setState(() => _isMetric = false),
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
                        _UnitRow(
                          icon: Icons.monitor_weight_outlined,
                          label: s.v2UnitWeightLabel,
                          value: _isMetric ? s.v2UnitKg : s.v2UnitLb,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _UnitRow(
                          icon: Icons.straighten_outlined,
                          label: s.v2UnitHeightLabel,
                          value: _isMetric ? s.v2UnitCm : s.v2UnitFtIn,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _UnitRow(
                          icon: Icons.route_outlined,
                          label: s.v2UnitDistanceLabel,
                          value: _isMetric ? s.v2UnitKm : s.v2UnitMi,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _UnitRow(
                          icon: Icons.calendar_today_outlined,
                          label: s.v2UnitDateFormatLabel,
                          value: _isMetric
                              ? s.v2UnitDateSample
                              : s.v2UnitDateSampleUs,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    s.v2LanguageSectionLabel,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < languages.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              color: SnaparaV2Colors.hairline,
                            ),
                          InkWell(
                            onTap: () {
                              setState(
                                () => _selectedLanguage = languages[i].$1,
                              );
                              widget.onLanguageSelected?.call(languages[i].$1);
                            },
                            borderRadius: BorderRadius.vertical(
                              top: i == 0
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                              bottom: i == languages.length - 1
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      languages[i].$2,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  _RadioIndicator(
                                    selected:
                                        _selectedLanguage == languages[i].$1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: SnaparaV2Colors.textMuted,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.v2LanguageChangeNote,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                            height: 1.4,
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

class _BackCircleButton extends StatelessWidget {
  const _BackCircleButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? SnaparaV2Colors.lime : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? SnaparaV2Colors.canvas
                : SnaparaV2Colors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _UnitRow extends StatelessWidget {
  const _UnitRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon, color: SnaparaV2Colors.textSecondary, size: 18),
          const SizedBox(width: 12),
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
          Text(
            value,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            color: SnaparaV2Colors.textMuted,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _RadioIndicator extends StatelessWidget {
  const _RadioIndicator({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: SnaparaV2Colors.lime,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check,
          color: SnaparaV2Colors.canvas,
          size: 14,
        ),
      );
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: SnaparaV2Colors.hairline, width: 1.5),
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