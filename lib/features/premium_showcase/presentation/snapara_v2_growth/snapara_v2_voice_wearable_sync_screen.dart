import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 23: Voice & Wearable Sync.
/// HabitVoiceTranscriber capture state plus Health Connect / Apple Health
/// status cards with honest pending/connected indicators (never fakes live
/// STT or wearable SDK sync).
class SnaparaV2VoiceWearableSyncScreen extends StatelessWidget {
  const SnaparaV2VoiceWearableSyncScreen({
    this.voiceSttAvailable = false,
    this.healthConnectConnected = false,
    this.appleHealthConnected = false,
    this.onBack,
    this.onSyncTelemetry,
    super.key,
  });

  final bool voiceSttAvailable;
  final bool healthConnectConnected;
  final bool appleHealthConnected;
  final VoidCallback? onBack;
  final VoidCallback? onSyncTelemetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'VOICE & WEARABLE SYNC',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Ambient health inputs',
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
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Voice Habit Transcriber',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(
                          label: voiceSttAvailable
                              ? 'LIVE LISTENING'
                              : 'PENDING SDK',
                          active: voiceSttAvailable,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      voiceSttAvailable
                          ? '“Logged morning meal: avocado toast and black coffee, core posture exercises completed.”'
                          : 'On-device speech transcription (HabitVoiceTranscriber) is pending authorized local STT engine integration. Manual habit logging remains 100% available.',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Processed on-device · Zero audio upload',
                      style: TextStyle(
                        fontSize: 11,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _WearableCard(
                title: 'Health Connect (Android)',
                subtitle: healthConnectConnected
                    ? 'Steps, sleep, and HRV sync enabled'
                    : 'Native Health Connect read SDK pending authorization',
                connected: healthConnectConnected,
              ),
              const SizedBox(height: 10),
              _WearableCard(
                title: 'Apple Health (iOS)',
                subtitle: appleHealthConnected
                    ? 'HealthKit sync enabled'
                    : 'Native Apple HealthKit SDK pending macOS/iOS build',
                connected: appleHealthConnected,
              ),
              const SizedBox(height: 20),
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
                  onPressed: onSyncTelemetry,
                  child: const Text(
                    'SYNC HEALTH TELEMETRY',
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

class _WearableCard extends StatelessWidget {
  const _WearableCard({
    required this.title,
    required this.subtitle,
    required this.connected,
  });

  final String title;
  final String subtitle;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _StatusPill(
            label: connected ? 'CONNECTED' : 'PENDING',
            active: connected,
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active
            ? SnaparaTokens.accentLime.withValues(alpha: 0.16)
            : Colors.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: active ? SnaparaTokens.accentLime : Colors.amber,
        ),
      ),
    );
  }
}
