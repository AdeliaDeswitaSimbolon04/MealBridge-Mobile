import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_mealbridge/main.dart';

void main() {
  testWidgets('MealBridge app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MealBridgeApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
