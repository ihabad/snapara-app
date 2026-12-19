import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_navigation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/workspace_section.dart';

/// Shared 5-tab bottom navigation in canonical Master Design System order:
/// Home | Mirror | Smart Camera [larger central button] | Reports | Journey.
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
      prominentIndex: SnaparaTab.smartCamera.index,
      destinations: [
        SnaparaDestination(
          s.navHome,
          Icons.home_outlined,
          () => context.go(SnaparaTab.home.path),
        ),
        SnaparaDestination(
          s.navMirror,
          Icons.auto_awesome_mosaic_outlined,
          () => context.go(SnaparaTab.mirror.path),
        ),
        SnaparaDestination(
          s.navSmartCamera,
          Icons.camera_alt_rounded,
          () => context.go(SnaparaTab.smartCamera.path),
        ),
        SnaparaDestination(
          s.navReports,
          Icons.insert_chart_outlined_rounded,
          () => context.go(SnaparaTab.reports.path),
        ),
        SnaparaDestination(
          s.navJourney,
          Icons.route_outlined,
          () => context.go(SnaparaTab.journey.path),
        ),
      ],
    );
  }
}
