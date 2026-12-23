import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_dashboard_screen.dart';

void main() {
  const disclaimerText =
      'AI-generated simulations and nutritional estimates are illustrative projections only—not guaranteed outcomes or medical advice. Operated by Flashframe Management LLC.';

  testWidgets(
    'SnaparaDashboardScreen toggles Logged/Simulated and Vault Lock while keeping compliance disclaimer visible',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaDashboardScreen()),
      );

      // Default state: Simulated + Vault Locked + disclaimer visible.
      expect(find.text('AI SIMULATION'), findsOneWidget);
      expect(find.text('VERIFIED CHECK-IN'), findsNothing);
      expect(find.text('Vault Locked'), findsOneWidget);
      expect(find.text(disclaimerText), findsOneWidget);

      // Switch to Logged mode.
      await tester.tap(find.text('Logged'));
      await tester.pumpAndSettle();

      expect(find.text('VERIFIED CHECK-IN'), findsOneWidget);
      expect(find.text('AI SIMULATION'), findsNothing);
      expect(find.text(disclaimerText), findsOneWidget);

      // Switch back to Simulated mode.
      await tester.tap(find.text('Simulated'));
      await tester.pumpAndSettle();

      expect(find.text('AI SIMULATION'), findsOneWidget);
      expect(find.text(disclaimerText), findsOneWidget);

      // Toggle Local Vault Guard switch.
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.text('Unlocked'), findsOneWidget);
      expect(find.text('Vault Locked'), findsNothing);
      expect(find.text(disclaimerText), findsOneWidget);
    },
  );
}
