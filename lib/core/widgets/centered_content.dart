import 'package:material_ui/material_ui.dart';

/// Keeps short content centered and allows it to scroll at larger text sizes.
class CenteredContent extends StatelessWidget {
  const CenteredContent({required this.child, super.key});

  static const _contentPadding = EdgeInsetsDirectional.fromSTEB(24, 16, 24, 16);
  static const _contentMaxWidth = 560.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: _contentPadding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          child: child,
        ),
      ),
    );
  }
}
