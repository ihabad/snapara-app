import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 36 — Snapara 2.0 Insufficient Evidence.
///
/// Fail-closed honest abstention when evidence is insufficient:
/// `Not enough evidence yet` + `Snapara will not guess from photos alone.`,
/// `Missing information` (`3 needed`), `What would help` rows, lime
/// `Capture guided photo` CTA, `Ask another question`, and confirmed 5-tab
/// bottom shell.
class V2InsufficientEvidenceScreen extends StatelessWidget {
  const V2InsufficientEvidenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final missing = [
      s.v2InsufficientMissing1,
      s.v2InsufficientMissing2,
      s.v2InsufficientMissing3,
    ];
    final helpers = [
      (
        Icons.camera_alt_outlined,
        s.v2InsufficientHelp1,
        SnaparaV2Routes.smartCapture,
      ),
      (
        Icons.photo_library_outlined,
        s.v2InsufficientHelp2,
        SnaparaV2Routes.magicImport,
      ),
      (
        Icons.favorite_outline_rounded,
        s.v2InsufficientHelp3,
        SnaparaV2Routes.connectHealth,
      ),
    ];

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.intelligenceHome);
                          }
                        },
                      ),
                      const Spacer(),
                      Text(
                        s.appTitle.toUpperCase(),
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Text(
                            '34',
                            style: TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: SnaparaV2Space.sm,
                          ),
                          child: Text(
                            s.v2InsufficientQuestion,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: SnaparaV2Colors.limeSoft,
                                size: 22,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.v2InsufficientTitle,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.v2InsufficientSubtitle,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2InsufficientMissingHeader,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2InsufficientThreeNeeded,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              for (var i = 0; i < missing.length; i++) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.radio_button_unchecked_rounded,
                                        size: 14,
                                        color: SnaparaV2Colors.textMuted,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          missing[i],
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2InsufficientHelpHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < helpers.length; i++) ...[
                                InkWell(
                                  onTap: () => context.go(helpers[i].$3),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SnaparaV2Space.md,
                                      vertical: SnaparaV2Space.sm + 3,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          helpers[i].$1,
                                          size: 17,
                                          color: SnaparaV2Colors.limeSoft,
                                        ),
                                        const SizedBox(
                                          width: SnaparaV2Space.sm + 2,
                                        ),
                                        Expanded(
                                          child: Text(
                                            helpers[i].$2,
                                            style: const TextStyle(
                                              color:
                                                  SnaparaV2Colors.textPrimary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: SnaparaV2Colors.textMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (i < helpers.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: SnaparaV2Colors.hairline,
                                  ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2InsufficientCaptureCta,
                          icon: Icons.camera_alt_outlined,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.smartCapture),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () =>
                                context.go(SnaparaV2Routes.intelligenceHome),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: SnaparaV2Colors.surfaceElevated,
                              foregroundColor: SnaparaV2Colors.textPrimary,
                              side: const BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: SnaparaV2Radius.control,
                              ),
                            ),
                            child: Text(
                              s.v2InsufficientAskAnother,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _InsufficientBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InsufficientBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.intelligence
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.intelligence
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.intelligence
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
