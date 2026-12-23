import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dealer/main.dart';

Future<void> openOtp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: DealerApp()));
  await tester.enterText(find.byType(TextFormField), '01712345678');
  await tester.tap(find.text('Send OTP'));
  await tester.pumpAndSettle();
  expect(find.text('Verify your number'), findsOneWidget);
}

void main() {
  testWidgets('rejects an invalid phone number', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DealerApp()));
    await tester.enterText(find.byType(TextFormField), '123');
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid mobile number'), findsOneWidget);
  });

  testWidgets('correct code opens the dashboard, then log out', (tester) async {
    await openOtp(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.text('Signed in as 01712345678'), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Dealer login'), findsOneWidget);
  });

  testWidgets('wrong code shows an error and clears the input', (tester) async {
    await openOtp(tester);
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      expect(find.text('Incorrect code. Please try again.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    }
  });

  testWidgets('resend unlocks after the countdown', (tester) async {
    await openOtp(tester);
    expect(find.text('Resend code'), findsNothing);
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Resend code in'), findsOneWidget);
  });

  testWidgets('back returns to the login screen with the number kept', (
    tester,
  ) async {
    await openOtp(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('01712345678'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
  });
}
