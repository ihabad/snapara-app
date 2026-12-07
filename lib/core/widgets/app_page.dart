import 'package:material_ui/material_ui.dart';

/// Shared shell for a page with a title and an optional primary action.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.body,
    this.floatingActionButton,
    super.key,
  });

  final String title;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: body),
      floatingActionButton: floatingActionButton,
    );
  }
}
