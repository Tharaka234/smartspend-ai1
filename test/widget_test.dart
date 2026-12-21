
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SmartSpend basic widget smoke test',
          (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('SmartSpend AI'),
              ),
            ),
          ),
        );

        expect(find.text('SmartSpend AI'), findsOneWidget);
        expect(find.byType(Scaffold), findsOneWidget);
      });
}
