import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:classora/app/classora_app.dart';

void main() {
  testWidgets('Classora opens the home screen in demo mode', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();

    expect(find.text('Classora'), findsOneWidget);
    expect(find.text('Learn. Connect. Grow.'), findsOneWidget);
    expect(find.text('Quick access'), findsOneWidget);
  });

  testWidgets('bottom navigation opens the messages screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();

    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('The lesson is ready for today.'), findsOneWidget);
  });
}
