import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 13 — Snapara 2.0 Empty Mirror.
///
/// Uses the confirmed 5-tab bottom shell (`Mirror`, `Capture`, `Chapters`,
/// `Intelligence`, `Me`) with `Mirror` active.
class V2EmptyMirrorScreen extends StatelessWidget {
  const V2EmptyMirrorScreen({
    this.onTabSelected,
    super.key,
  });

  final ValueChanged<SnaparaV2Tab>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final tabs = SnaparaV2Tab.values;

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
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const SnaparaBrandMark(size: 16),
                            const SizedBox(width: 6),
                            Text(
                              s.appTitle.toUpperCase(),
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2TabMirror,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2EmptyMirrorSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.lg),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.fromLTRB(
                            SnaparaV2Space.lg,
                            SnaparaV2Space.xl,
                            SnaparaV2Space.lg,
                            SnaparaV2Space.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: SnaparaV2Colors.surfaceElevated,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: SnaparaV2Colors.textSecondary,
                                    size: 26,
                                  ),
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.lg),
                              const SnaparaV2PageDots(
                                count: 4,
                                activeIndex: 3,
                              ),
                              const SizedBox(height: SnaparaV2Space.lg),
                              Text(
                                s.v2EmptyMirrorHeadline,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 18,
                                  height: 1.25,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              Text(
                                s.v2EmptyMirrorCaption,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.lg),
                              SnaparaV2PrimaryButton(
                                label: s.v2EmptyMirrorAddFirstPhoto,
                                icon: Icons.add_circle_outline_rounded,
                                onPressed: () =>
                                    context.go(SnaparaV2Routes.cameraPermission),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              SizedBox(
                                height: 46,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go(SnaparaV2Routes.magicImport),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        SnaparaV2Colors.surfaceElevated,
                                    foregroundColor:
                                        SnaparaV2Colors.textPrimary,
                                    side: const BorderSide(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.upload_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    s.v2EmptyMirrorImportHistory,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              TextButton.icon(
                                onPressed: () =>
                                    context.go(SnaparaV2Routes.demoTour),
                                style: TextButton.styleFrom(
                                  foregroundColor: SnaparaV2Colors.textPrimary,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                ),
                                iconAlignment: IconAlignment.end,
                                label: Text(s.v2EmptyMirrorExploreDemo),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: SnaparaV2Colors.obsidian,
                    border: Border(
                      top: BorderSide(color: SnaparaV2Colors.hairline),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: SnaparaV2Space.sm,
                    horizontal: SnaparaV2Space.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final tab in tabs)
                        InkWell(
                          onTap: () {
                            if (onTabSelected != null) {
                              onTabSelected!(tab);
                            } else if (tab == SnaparaV2Tab.capture) {
                              context.go(SnaparaV2Routes.cameraPermission);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  tab.icon,
                                  size: 20,
                                  color: tab == SnaparaV2Tab.mirror
                                      ? SnaparaV2Colors.lime
                                      : SnaparaV2Colors.textMuted,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tab.label(s),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: tab == SnaparaV2Tab.mirror
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: tab == SnaparaV2Tab.mirror
                                        ? SnaparaV2Colors.lime
                                        : SnaparaV2Colors.textMuted,
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}
