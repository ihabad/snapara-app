import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_showcase_shell.dart';

void main() {
  testWidgets(
    'SnaparaShowcaseShell switches cleanly across all 6 showcase screens',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaShowcaseShell()),
      );

      // 1. Dashboard (default)
      expect(find.text('Visual Preview Mode'), findsOneWidget);

      // 2. Onboarding
      await tester.tap(find.text('Onboarding'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Snapara'), findsOneWidget);

      // 3. Capture
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(find.text('Capture Studio'), findsOneWidget);

      // 4. Nutrition
      await tester.ensureVisible(find.text('Nutrition'));
      await tester.tap(find.text('Nutrition'));
      await tester.pumpAndSettle();
      expect(find.text('Nutrition & Habits'), findsOneWidget);

      // 5. Paywall
      await tester.ensureVisible(find.text('Paywall'));
      await tester.tap(find.text('Paywall'));
      await tester.pumpAndSettle();
      expect(find.text('Snapara Pro'), findsOneWidget);

      // 6. Vault
      await tester.ensureVisible(find.text('Vault'));
      await tester.tap(find.text('Vault'));
      await tester.pumpAndSettle();
      expect(find.text('Account & Vault'), findsOneWidget);
    },
  );
}
