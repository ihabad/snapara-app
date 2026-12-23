import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Confirmed Snapara 2.0 5-tab navigation shell.
enum SnaparaV2Tab {
  mirror,
  capture,
  chapters,
  intelligence,
  me;

  String label(AppLocalizations s) => switch (this) {
    SnaparaV2Tab.mirror => s.v2TabMirror,
    SnaparaV2Tab.capture => s.v2TabCapture,
    SnaparaV2Tab.chapters => s.v2TabChapters,
    SnaparaV2Tab.intelligence => s.v2TabIntelligence,
    SnaparaV2Tab.me => s.v2TabMe,
  };

  IconData get icon => switch (this) {
    SnaparaV2Tab.mirror => Icons.auto_awesome_outlined,
    SnaparaV2Tab.capture => Icons.camera_alt_outlined,
    SnaparaV2Tab.chapters => Icons.collections_bookmark_outlined,
    SnaparaV2Tab.intelligence => Icons.insights_outlined,
    SnaparaV2Tab.me => Icons.person_outline,
  };
}

/// Route paths for Snapara 2.0 Part 01 (Screens 01–04).
abstract final class SnaparaV2Routes {
  static const String splash = '/v2/splash';
  static const String welcome = '/v2/welcome';
  static const String demoTour = '/v2/demo-tour';
  static const String createAccount = '/v2/create-account';

  static const Set<String> publicEntryRoutes = {
    splash,
    welcome,
    demoTour,
    createAccount,
  };
}
