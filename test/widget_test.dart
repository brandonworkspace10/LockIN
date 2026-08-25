import 'package:flutter_test/flutter_test.dart';

import 'package:lockedin/main.dart';

void main() {
  testWidgets('Locked In launches to the Classes tab', (WidgetTester tester) async {
    await tester.pumpWidget(const LockedInApp());

    expect(find.text('Classes'), findsWidgets);
    expect(find.text('Algebra II'), findsOneWidget);
  });
}
