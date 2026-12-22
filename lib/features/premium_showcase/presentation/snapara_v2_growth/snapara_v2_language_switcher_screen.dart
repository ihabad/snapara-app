import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 21: 10-Language Switcher.
/// Locale picker for all 10 LTR languages (en, es, pt, de, zh, vi, id, th,
/// hi, fr) with honest coverage tags and active lime-green (#B6FF00) state.
class SnaparaV2LanguageSwitcherScreen extends StatefulWidget {
  const SnaparaV2LanguageSwitcherScreen({
    this.initialLocaleCode = 'en',
    this.onConfirmLocale,
    this.onBack,
    super.key,
  });

  final String initialLocaleCode;
  final ValueChanged<String>? onConfirmLocale;
  final VoidCallback? onBack;

  @override
  State<SnaparaV2LanguageSwitcherScreen> createState() =>
      _SnaparaV2LanguageSwitcherScreenState();
}

class _SnaparaV2LanguageSwitcherScreenState
    extends State<SnaparaV2LanguageSwitcherScreen> {
  static const _locales = [
    (code: 'en', label: 'English (US)', badge: '100% Verified', full: true),
    (code: 'es', label: 'Español', badge: '100% Verified', full: true),
    (code: 'pt', label: 'Português', badge: '100% Verified', full: true),
    (code: 'de', label: 'Deutsch', badge: 'EN Fallback (Legacy)', full: false),
    (code: 'zh', label: '简体中文', badge: 'EN Fallback (Legacy)', full: false),
    (code: 'vi', label: 'Tiếng Việt', badge: '100% Verified', full: true),
    (code: 'id', label: 'Bahasa Indonesia', badge: '100% Verified', full: true),
    (code: 'th', label: 'ไทย', badge: '100% Verified', full: true),
    (code: 'hi', label: 'हिन्दी', badge: 'EN Fallback (Legacy)', full: false),
    (code: 'fr', label: 'Français', badge: 'EN Fallback (Legacy)', full: false),
  ];

  late String _selectedCode = widget.initialLocaleCode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: widget.onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Text(
          'LANGUAGE & REGION',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Select Language',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'All 10 LTR languages locally supported (Arabic/RTL scoped separately)',
                style: TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              for (final loc in _locales) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _selectedCode = loc.code),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedCode == loc.code
                          ? SnaparaTokens.surfaceElevated
                          : SnaparaTokens.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedCode == loc.code
                            ? SnaparaTokens.accentLime
                            : SnaparaTokens.borderHairline,
                        width: _selectedCode == loc.code ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: loc.full
                                ? SnaparaTokens.accentLime.withValues(
                                    alpha: 0.14,
                                  )
                                : Colors.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            loc.badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: loc.full
                                  ? SnaparaTokens.accentSoft
                                  : Colors.amber,
                            ),
                          ),
                        ),
                        if (_selectedCode == loc.code) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: SnaparaTokens.accentLime,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => widget.onConfirmLocale?.call(_selectedCode),
                  child: const Text(
                    'CONFIRM LANGUAGE',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
