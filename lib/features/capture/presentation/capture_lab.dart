import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/capture_media.dart';
import '../domain/capture_section.dart';

part 'capture_camera_page.dart';
part 'capture_import_page.dart';
part 'capture_archive_page.dart';

enum CaptureLabScene { launcher, today, camera, intake, library }

extension on BuildContext {
  AppLocalizations get words => AppLocalizations.of(this);

  Map<CapturePose, String> get poseLabels => {
    CapturePose.front: words.showcaseFront,
    CapturePose.left: words.showcaseLeft,
    CapturePose.right: words.showcaseRight,
    CapturePose.back: words.showcaseBackPose,
  };

  void backToLab() {
    if (canPop()) {
      pop();
    } else {
      go(CaptureLabScene.launcher.path);
    }
  }
}

extension on CaptureLabScene {
  String get path => this == CaptureLabScene.launcher ? '/' : '/$name';
}

class CaptureLabApp extends StatefulWidget {
  const CaptureLabApp({
    required this.driver,
    required this.library,
    this.locale,
    this.journey = 'fixture-phase2e',
    this.initialScene = CaptureLabScene.camera,
    this.nativePicker = false,
    super.key,
  });

  final CaptureDriver driver;
  final CaptureLibrary library;
  final Locale? locale;
  final String journey;
  final CaptureLabScene initialScene;
  final bool nativePicker;

  @override
  State<CaptureLabApp> createState() => _CaptureLabAppState();
}

class _CaptureLabAppState extends State<CaptureLabApp>
    with WidgetsBindingObserver {
  late final _router = GoRouter(
    initialLocation: widget.initialScene.path,
    routes: [
      for (final scene in CaptureLabScene.values)
        GoRoute(
          path: scene.path,
          pageBuilder: (context, state) => snaparaPage(
            context: context,
            key: state.pageKey,
            child: switch (scene) {
              CaptureLabScene.launcher => const _Launcher(),
              CaptureLabScene.today => _SavedToday(
                saved: state.extra is CapturedPhoto,
              ),
              CaptureLabScene.camera => _CameraPage(
                driver: widget.driver,
                library: widget.library,
                journey: widget.journey,
              ),
              CaptureLabScene.intake => _ImportPage(
                library: widget.library,
                journey: widget.journey,
                pose: state.extra is CapturePose
                    ? state.extra! as CapturePose
                    : CapturePose.front,
                nativePicker: widget.nativePicker,
              ),
              CaptureLabScene.library => _ArchivePage(library: widget.library),
            },
          ),
        ),
    ],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      unawaited(widget.library.close().onError((_, _) {}));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    unawaited(widget.library.close().onError((_, _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    themeMode: ThemeMode.dark,
    locale: widget.locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    routerConfig: _router,
  );
}

class _Launcher extends StatelessWidget {
  const _Launcher();

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    return _CapturePage(
      title: s.showcaseCompositions,
      body: _PageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/brand/snapara-symbol-white.png',
              width: 46,
              height: 46,
              semanticLabel: s.showcaseBrand,
            ),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaHeading(s.showcaseBrand, page: true),
            const SizedBox(height: SnaparaSpace.lg),
            SnaparaGroup(
              rows: [
                for (final (scene, icon, title) in [
                  (
                    CaptureLabScene.camera,
                    Icons.camera_alt_outlined,
                    s.showcaseCamera,
                  ),
                  (
                    CaptureLabScene.intake,
                    Icons.add_photo_alternate_outlined,
                    s.labMagic,
                  ),
                  (
                    CaptureLabScene.library,
                    Icons.photo_library_outlined,
                    s.showcaseLibrary,
                  ),
                ])
                  SnaparaRow(
                    icon: icon,
                    title: title,
                    onTap: () => context.push<void>(scene.path),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedToday extends StatelessWidget {
  const _SavedToday({required this.saved});
  final bool saved;

  @override
  Widget build(BuildContext context) => _CapturePage(
    title: context.words.showcaseToday,
    onBack: context.backToLab,
    body: _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaHeading(context.words.showcaseTodayTitle, page: true),
          const SizedBox(height: SnaparaSpace.md),
          if (saved)
            Semantics(
              liveRegion: true,
              child: SnaparaRow(
                title: context.words.labSaved,
                icon: Icons.check_rounded,
                onTap: () => context.push<void>(CaptureLabScene.library.path),
              ),
            ),
        ],
      ),
    ),
  );
}

class _CapturePage extends StatelessWidget {
  const _CapturePage({
    required this.title,
    required this.body,
    this.onBack,
    this.trailing,
  });

  final String? title;
  final Widget body;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.palette.surface,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 0),
            child: SnaparaTopBar(
              title: title,
              leading: onBack == null
                  ? (trailing == null
                        ? null
                        : const SizedBox(width: SnaparaSpace.minTarget))
                  : IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      icon: Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_right_rounded
                            : Icons.chevron_left_rounded,
                      ),
                      onPressed: onBack,
                    ),
              trailing:
                  trailing ??
                  (onBack == null
                      ? null
                      : const SizedBox(width: SnaparaSpace.minTarget)),
              centerTitle: true,
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
            child: Text(
              context.words.showcaseReviewDisclosure,
              style: context.metadata,
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(child: body),
        ],
      ),
    ),
  );
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: SnaparaSpace.pageMaxWidth),
        child: child,
      ),
    ),
  );
}

class _CaptureStatus extends StatelessWidget {
  const _CaptureStatus({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.secondary,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Widget? secondary;
  final bool loading;

  @override
  Widget build(BuildContext context) => _PageScroll(
    child: Padding(
      padding: const EdgeInsets.only(top: SnaparaSpace.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ExcludeSemantics(
              child: Icon(
                icon,
                size: 36,
                color: context.palette.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Semantics(liveRegion: true, child: SnaparaHeading(title, page: true)),
          if (message != null) ...[
            const SizedBox(height: SnaparaSpace.md),
            Text(message!, style: context.readingText),
          ],
          if (loading) ...[
            const SizedBox(height: SnaparaSpace.lg),
            LinearProgressIndicator(
              value: MediaQuery.disableAnimationsOf(context) ? 0 : null,
              semanticsLabel: title,
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: SnaparaSpace.xl),
            action!,
          ],
          ?secondary,
        ],
      ),
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.image,
    required this.label,
    required this.onTap,
    this.detail,
    this.selected,
    this.statusIcon,
    super.key,
  });

  final Widget image;
  final String label;
  final String? detail;
  final bool? selected;
  final IconData? statusIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    enabled: onTap == null ? null : true,
    selected: selected,
    child: Material(
      color: context.palette.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: SnaparaShape.media,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: context.expandedText ? 1.35 : .83,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: SnaparaShape.media,
                    child: ColoredBox(
                      color: context.palette.surfaceContainer,
                      child: ExcludeSemantics(child: image),
                    ),
                  ),
                  if (selected != null)
                    PositionedDirectional(
                      end: 8,
                      top: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected!
                              ? context.palette.primary
                              : context.palette.surface,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            selected!
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 18,
                            color: selected!
                                ? context.palette.onPrimary
                                : context.palette.onSurface,
                          ),
                        ),
                      ),
                    ),
                  if (statusIcon != null)
                    PositionedDirectional(
                      start: 8,
                      bottom: 8,
                      child: ExcludeSemantics(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.palette.surfaceContainer,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(statusIcon, size: 17),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            Text(label, style: context.readingText),
            if (detail != null) Text(detail!, style: context.metadata),
          ],
        ),
      ),
    ),
  );
}

class _CaptureInputImage extends StatefulWidget {
  const _CaptureInputImage({required this.photo, required this.fit});
  final CaptureInput photo;
  final BoxFit fit;

  @override
  State<_CaptureInputImage> createState() => _CaptureInputImageState();
}

class _CaptureInputImageState extends State<_CaptureInputImage> {
  @override
  void didUpdateWidget(covariant _CaptureInputImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) _evict(oldWidget.photo);
  }

  void _evict(CaptureInput input) {
    if (input is NativePhoto) unawaited(MemoryImage(input.preview).evict());
  }

  @override
  void dispose() {
    _evict(widget.photo);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (widget.photo) {
    SamplePhoto photo => Image.asset(
      photo.asset,
      fit: widget.fit,
      semanticLabel: context.words.showcaseSamplePhoto,
    ),
    NativePhoto photo => Image.memory(
      photo.preview,
      fit: widget.fit,
      semanticLabel: context.words.showcaseSamplePhoto,
    ),
    UnavailablePick() => const Center(
      child: Icon(Icons.image_not_supported_outlined),
    ),
  };
}
