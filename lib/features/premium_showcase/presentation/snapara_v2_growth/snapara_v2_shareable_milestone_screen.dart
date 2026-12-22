import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 25: Shareable Milestone Card.
/// Privacy-safe anonymized progress summary card with identity/metric
/// redaction toggles, export CTA, and "Operated by Flashframe Management LLC."
/// attribution.
class SnaparaV2ShareableMilestoneScreen extends StatefulWidget {
  const SnaparaV2ShareableMilestoneScreen({
    this.onBack,
    this.onExportCard,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onExportCard;

  @override
  State<SnaparaV2ShareableMilestoneScreen> createState() =>
      _SnaparaV2ShareableMilestoneScreenState();
}

class _SnaparaV2ShareableMilestoneScreenState
    extends State<SnaparaV2ShareableMilestoneScreen> {
  bool _hideIdentity = true;
  bool _anonymizeMetrics = true;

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
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SHARE MILESTONE',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Export private progress card',
              style: TextStyle(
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MILESTONE SUMMARY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'SNAPARA TELEMETRY\nPROGRESS',
                      style: TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 18,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '12-Week Posture & Volume Achievement',
                      style: TextStyle(
                        fontSize: 11,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _MilestoneStat(
                            value: _anonymizeMetrics ? '•••' : '+14.2%',
                            label: 'Progress',
                          ),
                        ),
                        Expanded(
                          child: _MilestoneStat(
                            value: _anonymizeMetrics ? '•••' : '92/100',
                            label: 'Bio-Score',
                          ),
                        ),
                        const Expanded(
                          child: _MilestoneStat(
                            value: '14-Day',
                            label: 'Streak',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: SnaparaTokens.accentLime,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _hideIdentity
                                ? 'Anonymized: Identity, face, and location data removed'
                                : 'Identity visible on exported card',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Operated by Flashframe Management LLC.',
                      style: TextStyle(
                        fontSize: 10,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Hide Personal Identity & Avatar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Switch(
                          value: _hideIdentity,
                          activeThumbColor: SnaparaTokens.bgPure,
                          activeTrackColor: SnaparaTokens.accentLime,
                          onChanged: (v) => setState(() => _hideIdentity = v),
                        ),
                      ],
                    ),
                    const Divider(color: SnaparaTokens.borderHairline),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Anonymize Metric Details',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Switch(
                          value: _anonymizeMetrics,
                          activeThumbColor: SnaparaTokens.bgPure,
                          activeTrackColor: SnaparaTokens.accentLime,
                          onChanged: (v) =>
                              setState(() => _anonymizeMetrics = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: widget.onExportCard,
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text(
                    'EXPORT & SHARE CARD',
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

class _MilestoneStat extends StatelessWidget {
  const _MilestoneStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: SnaparaTokens.accentLime,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: SnaparaTokens.textMuted,
          ),
        ),
      ],
    );
  }
}
