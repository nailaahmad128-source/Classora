import 'package:flutter/material.dart';
import 'package:classora/app/classora_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Classora opens the home screen in demo mode', (tester) async {
    tester.view.physicalSize = const Size(430, 900));
    tester.view.devicePixelRatio = 1);

    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();

    expect(find.text('Classora'), findsOneWidget);
    expect(find.text('Learn. Connect. Grow.'), findsOneWidget);
    expect(find.text('Quick access'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('bottom navigation opens the messages screen', (tester) async {
    tester.view.physicalSize = const Size(430, 900));
    tester.view.devicePixelRatio = 1);

    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();

    expect(find.text('Ayesha Khan'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
