import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransition;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';
import 'snapara_components.dart';

class SnaparaScaffold extends StatelessWidget {
  const SnaparaScaffold({
    required this.content,
    this.header,
    this.dock,
    super.key,
  });

  final Widget content;
  final Widget? header;
  final Widget? dock;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom != 0;
    final visibleDock = keyboardOpen ? null : dock;
    return Scaffold(
      backgroundColor: context.palette.surface,
      body: SafeArea(
        bottom: visibleDock == null,
        child: Column(
          children: [
            ?header,
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsetsDirectional.fromSTEB(
                  SnaparaSpace.gutter,
                  SnaparaSpace.sm,
                  SnaparaSpace.gutter,
                  visibleDock != null
                      ? SnaparaSpace.xxl + SnaparaSpace.md
                      : SnaparaSpace.xl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: SnaparaSpace.pageMaxWidth,
                    ),
                    child: content,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: visibleDock,
    );
  }
}

class SnaparaTopBar extends StatelessWidget {
  const SnaparaTopBar({
    this.leading,
    this.trailing,
    this.title,
    this.centerTitle = false,
    super.key,
  });

  final Widget? leading;
  final Widget? trailing;
  final String? title;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
    child: Row(
      children: [
        ?leading,
        Expanded(
          child: title == null
              ? const SizedBox.shrink()
              : Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: context.readingText.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                  ),
                ),
        ),
        ?trailing,
      ],
    ),
  );
}

Future<T?> showSnaparaSheet<T>(
  BuildContext context, {
  required String title,
  required String closeLabel,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: context.palette.surfaceContainer,
  shape: const RoundedRectangleBorder(borderRadius: SnaparaShape.sheet),
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: SnaparaHeading(title)),
              SnaparaIconButton(
                label: closeLabel,
                icon: Icons.close_rounded,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Flexible(child: SingleChildScrollView(child: builder(context))),
        ],
      ),
    ),
  ),
);

Page<void> snaparaPage({
  required BuildContext context,
  required LocalKey key,
  required Widget child,
}) {
  if (MediaQuery.disableAnimationsOf(context)) {
    return NoTransitionPage<void>(key: key, child: child);
  }
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (Theme.of(context).platform == TargetPlatform.iOS) {
        return CupertinoPageTransition(
          primaryRouteAnimation: animation,
          secondaryRouteAnimation: secondaryAnimation,
          linearTransition: false,
          child: child,
        );
      }
      return FadeTransition(opacity: animation, child: child);
    },
  );
}
