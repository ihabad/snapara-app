import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 22: Large-Text Accessibility.
/// Dynamic text scale controls/preview demonstrating 1.3x–1.5x scaling with
/// Expanded guards on Local Vault Guard and Subscription Status so zero
/// clipping or truncation occurs.
class SnaparaV2AccessibilityScaleScreen extends StatefulWidget {
  const SnaparaV2AccessibilityScaleScreen({
    this.onBack,
    super.key,
  });

  final VoidCallback? onBack;

  @override
  State<SnaparaV2AccessibilityScaleScreen> createState() =>
      _SnaparaV2AccessibilityScaleScreenState();
}

class _SnaparaV2AccessibilityScaleScreenState
    extends State<SnaparaV2AccessibilityScaleScreen> {
  double _scaleFactor = 1.5;
  bool _vaultGuard = true;

  @override
  Widget build(BuildContext context) {
    final pct = (_scaleFactor * 100).round();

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
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'ACCESSIBILITY & SCALE',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              '${_scaleFactor.toStringAsFixed(1)}x Dynamic Type Test',
              style: const TextStyle(
                fontSize: 11,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: SnaparaTokens.accentLime.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: SnaparaTokens.accentLime.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Dynamic text scaling active ($pct%) · Auto-wrap enabled',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.accentSoft,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(_scaleFactor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SnaparaGlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LOCAL VAULT GUARD',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: SnaparaTokens.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'SQLCipher + libsodium offline protection · Zero clipping, zero truncation',
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.35,
                                    color: SnaparaTokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: _vaultGuard,
                            activeThumbColor: SnaparaTokens.bgPure,
                            activeTrackColor: SnaparaTokens.accentLime,
                            onChanged: (v) => setState(() => _vaultGuard = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SnaparaGlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SUBSCRIPTION STATUS',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: SnaparaTokens.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'FREE TIER · Store billing pending deployment',
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.35,
                                    color: SnaparaTokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: SnaparaTokens.accentLime,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'FREE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: SnaparaTokens.bgPure,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Dynamic Scale Adjuster',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '$pct% Scale',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: SnaparaTokens.accentLime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: SnaparaTokens.accentLime,
                        inactiveTrackColor: SnaparaTokens.surfaceBase,
                        thumbColor: SnaparaTokens.accentLime,
                      ),
                      child: Slider(
                        value: _scaleFactor,
                        min: 1.0,
                        max: 1.5,
                        divisions: 5,
                        onChanged: (v) => setState(() => _scaleFactor = v),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
