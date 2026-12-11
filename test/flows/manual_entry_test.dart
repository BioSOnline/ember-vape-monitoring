import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ember/widgets/manual_entry_dialog.dart';

void main() {
  group('ManualEntryDialog Widget Tests', () {
    Widget createDialogHost() {
      return const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ManualEntryDialog(),
          ),
        ),
      );
    }

    testWidgets('Renders quick-count presets, Now button, and updates puff count',
        (WidgetTester tester) async {
      await tester.pumpWidget(createDialogHost());
      await tester.pumpAndSettle();

      expect(find.text('Log Usage Manually'), findsOneWidget);
      expect(find.text('Save Log (1 Puff)'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('+3'), findsOneWidget);
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget);
      expect(find.text('Now'), findsOneWidget);

      await tester.tap(find.text('+5'));
      await tester.pump();
      expect(find.text('Save Log (5 Puffs)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(find.text('Save Log (6 Puffs)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
      expect(find.text('Save Log (5 Puffs)'), findsOneWidget);
    });
  });
}
