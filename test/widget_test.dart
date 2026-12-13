import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:classora/app/classora_app.dart';

void setMobileView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Classora opens the home screen', (tester) async {
    setMobileView(tester);
    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();
    expect(find.text('Classora'), findsOneWidget);
    expect(find.text('Learn. Connect. Grow.'), findsOneWidget);
    expect(find.text('Quick access'), findsOneWidget);
  });

  testWidgets('bottom navigation opens messages', (tester) async {
    setMobileView(tester);
    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();
    expect(find.text('Ayesha Khan'), findsOneWidget);
  });

  testWidgets('quick access opens a working feature page', (tester) async {
    setMobileView(tester);
    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quran').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Your Quran and Qaida learning resources.'),
      findsOneWidget,
    );
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('classroom create action adds a class', (tester) async {
    setMobileView(tester);
    await tester.pumpWidget(const ClassoraApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classroom').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create classroom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Test class');
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();
    expect(find.text('Test class'), findsOneWidget);
  });
}
