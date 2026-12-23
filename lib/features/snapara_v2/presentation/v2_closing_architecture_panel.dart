import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Closing Panel: Navigation Architecture.
class V2ClosingArchitecturePanel extends StatelessWidget {
  const V2ClosingArchitecturePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    final pillars = <(String, String)>[
      (SnaparaV2Tab.mirror.label(s), s.v2ClosingMirrorDesc),
      (SnaparaV2Tab.capture.label(s), s.v2ClosingCaptureDesc),
      (SnaparaV2Tab.chapters.label(s), s.v2ClosingChaptersDesc),
      (SnaparaV2Tab.intelligence.label(s), s.v2ClosingIntelligenceDesc),
      (SnaparaV2Tab.me.label(s), s.v2ClosingMeDesc),
    ];

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 4,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.lime,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.v2ClosingTitle,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.v2ClosingSubtitle,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < pillars.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: SnaparaV2Colors.lime,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pillars[i].$1,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pillars[i].$2,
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
                  ),
                ],
                const SizedBox(height: 28),
                Text(
                  s.v2ClosingTaglineLine1,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.v2ClosingTaglineLine2,
                  style: const TextStyle(
                    color: SnaparaV2Colors.lime,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
