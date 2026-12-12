import 'package:classora/core/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Classora opens its home screen in demo mode', (tester) async {
    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();
    expect(find.text('Classora'), findsOneWidget);
    expect(find.text('Every class,\none place.'), findsOneWidget);
  });
}
