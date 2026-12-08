import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_navigation.dart';
import '../../core/widgets/snapara_scaffold.dart';
import '../../l10n/generated/app_localizations.dart';
import 'showcase_journey.dart';
import 'showcase_library.dart';
import 'showcase_media.dart';
import 'showcase_profile.dart';
import 'showcase_studio.dart';
import 'showcase_widgets.dart';

enum ShowcaseScene {
  welcome,
  signIn,
  today,
  progress,
  library,
  camera,
  compare,
  lifestyle,
  reports,
  profile;

  String get path => '/$name';

  String label(AppLocalizations strings) => switch (this) {
    welcome => strings.showcaseWelcome,
    signIn => strings.authSignIn,
    today => strings.showcaseToday,
    progress => strings.showcaseProgress,
    library => strings.showcaseLibrary,
    camera => strings.showcaseCamera,
    compare => strings.showcaseComparePhotos,
    lifestyle => strings.showcaseLifestyle,
    reports => strings.showcaseStudio,
    profile => strings.showcaseProfile,
  };
}

enum ShowcaseLibraryFixture {
  populated,
  sparse,
  empty;

  String get path => '${ShowcaseScene.library.path}?sample=$name';
}

class ShowcaseApp extends StatefulWidget {
  const ShowcaseApp({
    this.initialScene = ShowcaseScene.welcome,
    this.initialLocale = const Locale('en'),
    this.reviewCapture = false,
    super.key,
  });

  final ShowcaseScene initialScene;
  final Locale initialLocale;
  final bool reviewCapture;

  @override
  State<ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<ShowcaseApp> {
  late Locale _locale = widget.initialLocale;
  late final GoRouter _router = GoRouter(
    initialLocation: widget.initialScene.path,
    routes: [
      for (final scene in ShowcaseScene.values)
        GoRoute(
          path: scene.path,
          pageBuilder: (context, state) => snaparaPage(
            context: context,
            key: ValueKey(state.uri.toString()),
            child: _PreviewFrame(
              scene: scene,
              libraryFixture: switch (state.uri.queryParameters['sample']) {
                'sparse' => ShowcaseLibraryFixture.sparse,
                'empty' => ShowcaseLibraryFixture.empty,
                _ => ShowcaseLibraryFixture.populated,
              },
              reviewCapture: widget.reviewCapture,
              onLocaleChanged: (locale) => setState(() => _locale = locale),
            ),
          ),
        ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    onGenerateTitle: (context) => context.strings.showcaseBrand,
    debugShowCheckedModeBanner: false,
    locale: _locale,
    routerConfig: _router,
    theme: AppTheme.dark,
    themeMode: ThemeMode.dark,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
  );
}

class _PreviewFrame extends StatelessWidget {
  const _PreviewFrame({
    required this.scene,
    required this.libraryFixture,
    required this.reviewCapture,
    required this.onLocaleChanged,
  });

  final ShowcaseScene scene;
  final ShowcaseLibraryFixture libraryFixture;
  final bool reviewCapture;
  final ValueChanged<Locale> onLocaleChanged;

  Future<void> _openIndex(BuildContext context) async {
    final strings = context.strings;
    final paths = {
      for (final item in ShowcaseScene.values) item.path: item.label(strings),
      ShowcaseLibraryFixture.sparse.path: strings.showcaseLibrarySparse,
      ShowcaseLibraryFixture.empty.path: strings.showcaseLibraryEmpty,
    };
    final selected = await showSnaparaSheet<String>(
      context,
      title: strings.showcaseCompositions,
      closeLabel: strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        surface: false,
        rows: [
          for (final entry in paths.entries)
            SnaparaRow(
              icon: Icons.arrow_forward_rounded,
              title: entry.value,
              onTap: () => Navigator.pop(context, entry.key),
            ),
        ],
      ),
    );
    if (selected != null && context.mounted) context.go(selected);
  }

  Future<void> _openLanguages(BuildContext context) async {
    final strings = context.strings;
    const options = [
      ('en', 'English'),
      ('es', 'Español'),
      ('th', 'ไทย'),
      ('id', 'Bahasa Indonesia'),
      ('vi', 'Tiếng Việt'),
    ];
    final selected = await showSnaparaSheet<Locale>(
      context,
      title: strings.showcaseLanguage,
      closeLabel: strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        rows: [
          for (final (code, name) in options)
            SnaparaRow(
              icon: Localizations.localeOf(context).languageCode == code
                  ? Icons.check_rounded
                  : Icons.language_rounded,
              title: name,
              onTap: () => Navigator.pop(context, Locale(code)),
            ),
        ],
      ),
    );
    if (selected != null) onLocaleChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    void go(ShowcaseScene target) => context.go(target.path);
    void open(ShowcaseScene target) => context.push<void>(target.path);
    void back(ShowcaseScene fallback) {
      if (context.canPop()) {
        context.pop();
      } else {
        go(fallback);
      }
    }

    final showDock = switch (scene) {
      ShowcaseScene.today ||
      ShowcaseScene.progress ||
      ShowcaseScene.lifestyle ||
      ShowcaseScene.reports => true,
      _ => false,
    };
    final selectedIndex = switch (scene) {
      ShowcaseScene.today => 0,
      ShowcaseScene.progress => 1,
      ShowcaseScene.lifestyle => 3,
      ShowcaseScene.reports => 4,
      _ => -1,
    };
    final page = switch (scene) {
      ShowcaseScene.welcome => WelcomePreview(
        onSignIn: () => open(ShowcaseScene.signIn),
        onLanguage: () => _openLanguages(context),
      ),
      ShowcaseScene.signIn => SignInPreview(
        onBack: () => back(ShowcaseScene.welcome),
      ),
      ShowcaseScene.today => TodayPreview(
        onCapture: () => open(ShowcaseScene.camera),
        onCompare: () => open(ShowcaseScene.compare),
        onProfile: () => open(ShowcaseScene.profile),
      ),
      ShowcaseScene.progress => ProgressPreview(
        onCompare: () => open(ShowcaseScene.compare),
        onLibrary: () => open(ShowcaseScene.library),
      ),
      ShowcaseScene.library => LibraryPreview(
        initiallyEmpty: libraryFixture == ShowcaseLibraryFixture.empty,
        initiallySparse: libraryFixture == ShowcaseLibraryFixture.sparse,
        onBack: () => back(ShowcaseScene.progress),
      ),
      ShowcaseScene.camera => CameraPreview(
        onBack: () => back(ShowcaseScene.today),
      ),
      ShowcaseScene.compare => ComparePreview(
        onBack: () => back(ShowcaseScene.progress),
      ),
      ShowcaseScene.lifestyle => const LifestylePreview(),
      ShowcaseScene.reports => const ReportsPreview(),
      ShowcaseScene.profile => ProfilePreview(
        onBack: () => back(ShowcaseScene.today),
        onLanguage: () => _openLanguages(context),
      ),
    };
    return SnaparaScaffold(
      header: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 0),
        child: reviewCapture
            ? Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 2, 12, 2),
                  child: Text(
                    strings.showcaseReviewDisclosure,
                    style: context.metadata,
                  ),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.showcasePreview,
                      style: context.metadata,
                    ),
                  ),
                  SnaparaIconButton(
                    label: strings.showcaseCompositions,
                    icon: Icons.grid_view_rounded,
                    onPressed: () => _openIndex(context),
                  ),
                ],
              ),
      ),
      content: page,
      dock: showDock
          ? SnaparaNavigation(
              menuLabel: strings.showcaseDestinations,
              closeLabel: strings.showcaseClose,
              selectedIndex: selectedIndex,
              prominentIndex: 2,
              destinations: [
                SnaparaDestination(
                  strings.showcaseToday,
                  Icons.today_rounded,
                  () => go(ShowcaseScene.today),
                ),
                SnaparaDestination(
                  strings.showcaseProgress,
                  Icons.insights_rounded,
                  () => go(ShowcaseScene.progress),
                ),
                SnaparaDestination(
                  strings.showcaseCapture,
                  Icons.camera_alt_outlined,
                  () => open(ShowcaseScene.camera),
                ),
                SnaparaDestination(
                  strings.showcaseLifestyle,
                  Icons.favorite_border_rounded,
                  () => go(ShowcaseScene.lifestyle),
                ),
                SnaparaDestination(
                  strings.showcaseReports,
                  Icons.insert_chart_outlined_rounded,
                  () => go(ShowcaseScene.reports),
                ),
              ],
            )
          : null,
    );
  }
}
