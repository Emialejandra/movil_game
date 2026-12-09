// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_gravity_ball/main.dart';

void main() {
  testWidgets('Gravity app starts with a playable menu',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GravityApp());

    expect(find.text('Gravity Ball · Flutter'), findsOneWidget);
    expect(find.text('GRAVITY BALL'), findsOneWidget);
    expect(find.text('Jugar / continuar'), findsOneWidget);
    expect(find.textContaining('Z: 0.0 m/s²'), findsOneWidget);
  });

  testWidgets('keeps the active game when the app loses focus',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GravityApp());
    await tester.tap(find.text('Jugar / continuar'));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Jugar / continuar'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Jugar / continuar'), findsNothing);
  });
}
