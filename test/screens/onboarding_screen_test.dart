import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_scanner/screens/onboarding_screen.dart';
import 'package:permission_scanner/utils/app_colors.dart';

void main() {
  testWidgets('OnboardingScreen advances slides and triggers onComplete', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: OnboardingScreen(onComplete: () => completed = true),
      ),
    );

    expect(find.text('100% Offline Privacy Audit'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('See Permissions & Trackers Clearly'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Verify Features & Watch Updates'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pump();

    expect(completed, isTrue);
  });
}
