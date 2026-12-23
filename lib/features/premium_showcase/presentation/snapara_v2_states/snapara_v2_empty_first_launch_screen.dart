import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 16: Empty & First-Launch.
/// Zero-history Today view with "Your baseline starts here", quiet
/// "On-Device Only" pill, single lime-green (#B6FF00) "TAKE FIRST SCAN · 2 MIN"
/// CTA, and local offline setup note.
class SnaparaV2EmptyFirstLaunchScreen extends StatelessWidget {
  const SnaparaV2EmptyFirstLaunchScreen({
    this.dateLabel = 'Today · Tue, Dec 22',
    this.onTakeFirstScan,
    super.key,
  });

  final String dateLabel;
  final VoidCallback? onTakeFirstScan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: SnaparaTokens.borderHairline),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome to Snapara',
                          style: TextStyle(
                            fontFamily: '.SF Pro Display',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 20,
                    color: SnaparaTokens.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: SnaparaTokens.borderHairline),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 13,
                        color: SnaparaTokens.textMuted,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'On-Device Only',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceBase,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: SnaparaTokens.accentLime.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.accessibility_new_rounded,
                    size: 64,
                    color: SnaparaTokens.accentLime,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Your baseline starts here',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Capture your first on-device scan to calibrate your body baseline and initialize your local vault.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onTakeFirstScan,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text(
                    'TAKE FIRST SCAN · 2 MIN',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SnaparaGlassCard(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: SnaparaTokens.textMuted,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Local offline setup · Zero cloud upload · Takes under 2 minutes',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: SnaparaTokens.textMuted,
                        ),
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
