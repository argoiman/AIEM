
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';

void main() {
  testWidgets('AIEM app renders successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const AIEMApp());

    expect(
      find.text('AIEM - All In Event Management'),
      findsOneWidget,
    );
  });
}
