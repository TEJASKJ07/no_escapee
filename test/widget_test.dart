import 'package:flutter_test/flutter_test.dart';
import 'package:no_escapee/main.dart';

void main() {
  testWidgets('NoEscapee renders dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const NoEscapeeApp(uid: 'test'));
    expect(find.text('NoEscapee'), findsOneWidget);
  });
}
