import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hand_aura/main.dart';

void main() {
  testWidgets('HandAura app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HandAuraApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
