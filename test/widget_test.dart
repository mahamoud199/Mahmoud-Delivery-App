import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mahmoud_delivery/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MahmoudDeliveryApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
