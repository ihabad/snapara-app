import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 15: Profile & Settings.
/// User summary, 10-language selector entry, Health Connect toggle,
/// push/telemetry notification toggles, key rotation status, and
/// "Operated by Flashframe Management LLC." attribution.
class SnaparaV2ProfileSettingsScreen extends StatefulWidget {
  const SnaparaV2ProfileSettingsScreen({
    this.displayName = 'Ihab A.',
    this.handle = '@ihab.snapara',
    this.tierLabel = 'FREE',
    this.onBack,
    this.onOpenLanguage,
    this.onOpenKeyRotation,
    super.key,
  });

  final String displayName;
  final String handle;
  final String tierLabel;
  final VoidCallback? onBack;
  final VoidCallback? onOpenLanguage;
  final VoidCallback? onOpenKeyRotation;

  @override
  State<SnaparaV2ProfileSettingsScreen> createState() =>
      _SnaparaV2ProfileSettingsScreenState();
}

class _SnaparaV2ProfileSettingsScreenState
    extends State<SnaparaV2ProfileSettingsScreen> {
  bool _healthConnectEnabled = false;
  bool _notificationsEnabled = true;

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
                  color: SnaparaTokens.accentLime,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Text(
          'PROFILE & SETTINGS',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize: 14,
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
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: SnaparaTokens.surfaceBase,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: SnaparaTokens.accentLime,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: SnaparaTokens.accentLime,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.displayName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SnaparaTokens.textPrimary,
                                ),
                              ),
                              Text(
                                widget.handle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: SnaparaTokens.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: SnaparaTokens.accentLime,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.tierLabel,
                                  style: const TextStyle(
                                    fontSize: 10,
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
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Expanded(
                          child: _ProfileStat(value: '124', label: 'Check-Ins'),
                        ),
                        Expanded(
                          child: _ProfileStat(value: '0', label: 'Credits'),
                        ),
                        Expanded(
                          child: _ProfileStat(value: '6', label: 'Journeys'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onOpenLanguage,
                child: SnaparaGlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Language',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'English (US)',
                              style: TextStyle(
                                fontSize: 11,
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
                          color: SnaparaTokens.surfaceBase,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: SnaparaTokens.borderHairline,
                          ),
                        ),
                        child: const Text(
                          '10 Languages',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Health Connect Integration',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: _healthConnectEnabled,
                      activeThumbColor: SnaparaTokens.bgPure,
                      activeTrackColor: SnaparaTokens.accentLime,
                      onChanged: (v) =>
                          setState(() => _healthConnectEnabled = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Push & Telemetry Notifications',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: _notificationsEnabled,
                      activeThumbColor: SnaparaTokens.bgPure,
                      activeTrackColor: SnaparaTokens.accentLime,
                      onChanged: (v) =>
                          setState(() => _notificationsEnabled = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onOpenKeyRotation,
                child: const SnaparaGlassCard(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enclave Key Rotation',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Automatic · Last rotated 2 days ago',
                              style: TextStyle(
                                fontSize: 11,
                                color: SnaparaTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: SnaparaTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Operated by Flashframe Management LLC.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: SnaparaTokens.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SnaparaTokens.textMuted,
          ),
        ),
      ],
    );
  }
}
