import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 03 — Snapara 2.0 Demo Archive Tour.
///
/// Isolated, clearly labeled preview of the 5-tab Snapara 2.0 shell
/// (`Mirror`, `Capture`, `Chapters`, `Intelligence`, `Me`). Never reads or
/// writes private vault records.
class V2DemoArchiveTourScreen extends StatefulWidget {
  const V2DemoArchiveTourScreen({super.key});

  @override
  State<V2DemoArchiveTourScreen> createState() =>
      _V2DemoArchiveTourScreenState();
}

class _V2DemoArchiveTourScreenState extends State<V2DemoArchiveTourScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final tabs = SnaparaV2Tab.values;
    final activeTab = tabs[_selectedIndex];
    final description = switch (activeTab) {
      SnaparaV2Tab.mirror => s.v2DemoTabMirrorBody,
      SnaparaV2Tab.capture => s.v2DemoTabCaptureBody,
      SnaparaV2Tab.chapters => s.v2DemoTabChaptersBody,
      SnaparaV2Tab.intelligence => s.v2DemoTabIntelligenceBody,
      SnaparaV2Tab.me => s.v2DemoTabMeBody,
    };

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.sm,
          vertical: SnaparaV2Space.xs,
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: SnaparaV2Colors.textPrimary,
              ),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.welcome);
                }
              },
            ),
            const SizedBox(width: SnaparaV2Space.xs),
            Expanded(
              child: Text(
                s.v2DemoTourTitle,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SnaparaV2Badge(label: s.v2DemoIsolatedBadge, accent: true),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2DemoTourSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 15,
              height: 1.45,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++) ...[
                  ChoiceChip(
                    label: Text(tabs[i].label(s)),
                    avatar: Icon(
                      tabs[i].icon,
                      size: 16,
                      color: i == _selectedIndex
                          ? SnaparaV2Colors.onLime
                          : SnaparaV2Colors.limeSoft,
                    ),
                    selected: i == _selectedIndex,
                    onSelected: (_) => setState(() => _selectedIndex = i),
                    selectedColor: SnaparaV2Colors.lime,
                    backgroundColor: SnaparaV2Colors.surfaceElevated,
                    labelStyle: TextStyle(
                      color: i == _selectedIndex
                          ? SnaparaV2Colors.onLime
                          : SnaparaV2Colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    side: const BorderSide(color: SnaparaV2Colors.hairline),
                  ),
                  if (i < tabs.length - 1)
                    const SizedBox(width: SnaparaV2Space.sm),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.surfaceElevated,
                        borderRadius: SnaparaV2Radius.control,
                        border: Border.all(
                          color: SnaparaV2Colors.lime.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(
                        activeTab.icon,
                        color: SnaparaV2Colors.lime,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: SnaparaV2Space.md),
                    Expanded(
                      child: Text(
                        activeTab.label(s),
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.md),
                Text(
                  description,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textSecondary,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.lg),
                SnaparaV2Card(
                  color: SnaparaV2Colors.obsidian,
                  padding: const EdgeInsets.all(SnaparaV2Space.md),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        color: SnaparaV2Colors.limeSoft,
                        size: 20,
                      ),
                      const SizedBox(width: SnaparaV2Space.md),
                      Expanded(
                        child: Text(
                          s.v2DemoIsolationNotice,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomBar: SnaparaV2PrimaryButton(
        label: s.v2DemoCreateAccountAction,
        onPressed: () => context.go(SnaparaV2Routes.createAccount),
      ),
    );
  }
}
