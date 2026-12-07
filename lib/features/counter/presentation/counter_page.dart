import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/centered_content.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/counter_repository.dart';
import 'counter_controller.dart';

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  final _controller = CounterController(InMemoryCounterRepository());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppPage(
      title: strings.counterPageTitle,
      body: CenteredContent(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.counterDescription, textAlign: TextAlign.center),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Semantics(
                liveRegion: true,
                child: Text(
                  strings.counterValue(_controller.value),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _controller.increment,
        tooltip: strings.counterIncrement,
        child: const Icon(Icons.add),
      ),
    );
  }
}
