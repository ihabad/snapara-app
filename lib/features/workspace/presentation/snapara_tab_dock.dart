import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_navigation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/workspace_section.dart';

/// Shared 5-tab bottom dock preserving Today, Progress, Capture, Lifestyle,
/// and Reports in canonical order across top-level settings and studio views.
class SnaparaTabDock extends StatelessWidget {
  const SnaparaTabDock({this.selectedTab, super.key});

  final SnaparaTab? selectedTab;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaNavigation(
      menuLabel: s.showcaseDestinations,
      closeLabel: s.showcaseClose,
      selectedIndex: selectedTab?.index ?? -1,
      prominentIndex: SnaparaTab.capture.index,
      destinations: [
        SnaparaDestination(
          s.showcaseToday,
          Icons.today_rounded,
          () => context.go(SnaparaTab.today.path),
        ),
        SnaparaDestination(
          s.showcaseProgress,
          Icons.insights_rounded,
          () => context.go(SnaparaTab.progress.path),
        ),
        SnaparaDestination(
          s.showcaseCapture,
          Icons.camera_alt_outlined,
          () => context.go(SnaparaTab.capture.path),
        ),
        SnaparaDestination(
          s.showcaseLifestyle,
          Icons.favorite_border_rounded,
          () => context.go(SnaparaTab.lifestyle.path),
        ),
        SnaparaDestination(
          s.showcaseReports,
          Icons.insert_chart_outlined_rounded,
          () => context.go(SnaparaTab.reports.path),
        ),
      ],
    );
  }
}
