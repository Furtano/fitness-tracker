import 'package:flutter_test/flutter_test.dart';

import 'package:fitness_tracker/main.dart';

void main() {
  testWidgets('App starts and renders root widget', (WidgetTester tester) async {
    await tester.pumpWidget(const FitnessTrackerApp());
    await tester.pump();

    expect(find.byType(FitnessTrackerApp), findsOneWidget);
  });
}
