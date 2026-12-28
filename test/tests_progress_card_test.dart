import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/session/test_store.dart';
import 'package:voice_trainer/ui/tests_screen.dart';

void main() {
  testWidgets('TestsProgressCard hidden when empty, shows last value', (
    tester,
  ) async {
    final store = TestStore(null);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TestsProgressCard(store: store)),
      ),
    );
    expect(find.text('Тесты'), findsNothing);
    final id = selfTests.first.id;
    await store.add(TestResult(id, DateTime(2026, 12, 1), 10));
    await store.add(TestResult(id, DateTime(2026, 12, 15), 12));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TestsProgressCard(store: store)),
      ),
    );
    expect(find.text('Тесты'), findsOneWidget);
    expect(find.textContaining('12'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
