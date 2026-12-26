import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hrshift_mobile/core/theme.dart';

void main() {
  testWidgets('ShiftBand hiện đủ ba ca', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ShiftBand())));
    for (final name in ['Sáng', 'Chiều', 'Tối']) {
      expect(find.text(name), findsOneWidget);
    }
  });
}
