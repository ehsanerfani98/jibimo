import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// تست دودی: بارگذاری بدون خطا
void main() {
  testWidgets('smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('جیبیمو'))));
    expect(find.text('جیبیمو'), findsOneWidget);
  });
}
