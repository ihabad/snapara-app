import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 03 — Snapara 2.0 Demo Archive Tour.
///
/// Strictly isolated sample-data preview before account creation. Never reads
/// or writes private device vault storage.
class V2DemoArchiveTourScreen extends StatefulWidget {
  const V2DemoArchiveTourScreen({super.key});

  @override
  State<V2DemoArchiveTourScreen> createState() =>
      _V2DemoArchiveTourScreenState();
}

class _V2DemoArchiveTourScreenState extends State<V2DemoArchiveTourScreen> {
  int _selectedIndex = 0;

  void _exitDemo(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final items = [
      (
        icon: Icons.compare_outlined,
        title: s.v2TabMirror,
        subtitle: s.v2DemoRowMirrorSubtitle,
        caption: s.v2WelcomeFeatureMirror,
      ),
      (
        icon: Icons.collections_bookmark_outlined,
        title: s.v2TabChapters,
        subtitle: s.v2DemoRowChaptersSubtitle,
        caption: s.v2TabChapters,
      ),
      (
        icon: Icons.auto_awesome_outlined,
        title: s.v2TabIntelligence,
        subtitle: s.v2DemoRowIntelligenceSubtitle,
        caption: s.v2TabIntelligence,
      ),
      (
        icon: Icons.movie_creation_outlined,
        title: s.v2DemoRowFilmTitle,
        subtitle: s.v2DemoRowFilmSubtitle,
        caption: s.v2WelcomeFeatureFilms,
      ),
    ];

    final active = items[_selectedIndex];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          SnaparaV2Space.gutter,
          SnaparaV2Space.sm,
          SnaparaV2Space.gutter,
          0,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SnaparaV2CircleIconButton(
            icon: Icons.close_rounded,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => _exitDemo(context),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: SnaparaV2Colors.lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                s.v2DemoIsolatedBadge,
                style: const TextStyle(
                  color: SnaparaV2Colors.limeSoft,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2DemoTourTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2DemoIsolationNotice,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2TimelineHero(height: 168, caption: active.caption),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  _DemoPreviewRow(
                    icon: items[i].icon,
                    title: items[i].title,
                    subtitle: items[i].subtitle,
                    selected: i == _selectedIndex,
                    onTap: () => setState(() => _selectedIndex = i),
                  ),
                  if (i < items.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: SnaparaV2Colors.hairline,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PageDots(count: items.length, activeIndex: _selectedIndex),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2PrimaryButton(
            label: s.v2DemoCreateAccountAction,
            onPressed: () => context.go(SnaparaV2Routes.createAccount),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _exitDemo(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2DemoExitAction),
          ),
        ],
      ),
    );
  }
}

class _DemoPreviewRow extends StatelessWidget {
  const _DemoPreviewRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected
            ? SnaparaV2Colors.surfaceElevated
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.md + 2,
          vertical: SnaparaV2Space.sm + 3,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? SnaparaV2Colors.lime
                  : SnaparaV2Colors.limeSoft,
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: SnaparaV2Colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
