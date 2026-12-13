import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_scanner/screens/about_screen.dart';
import 'package:permission_scanner/utils/app_colors.dart';

void main() {
  testWidgets('AboutScreen renders Share app and Rate app actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: const AboutScreen(),
      ),
    );

    expect(find.text('Permission Scanner'), findsOneWidget);
    expect(find.text('Share app'), findsOneWidget);
    expect(find.text('Rate app'), findsOneWidget);
    expect(find.text('Capabilities'), findsOneWidget);
  });
}
