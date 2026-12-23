import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dealer/features/auth/auth_repository.dart';
import 'package:dealer/main.dart';

class RejectingRepository extends FakeAuthRepository {
  @override
  Future<void> login({
    required String username,
    required String phone,
    required String password,
  }) async => throw const AuthException('Wrong username or password.');
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> submitLogin(WidgetTester tester) async {
  // await tester.enterText(field('Username'), 'dealer1');
  await tester.enterText(field('Mobile number'), '01712345678');
  // await tester.enterText(field('Password'), 'secret');
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}

Future<void> openOtp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: DealerApp()));
  await submitLogin(tester);
  expect(find.text('Verify your number'), findsOneWidget);
}

void main() {
  testWidgets('requires a valid mobile number', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DealerApp()));
    await tester.enterText(field('Mobile number'), '123');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    // expect(find.text('Enter your username'), findsOneWidget);
    expect(find.text('Enter a valid mobile number'), findsOneWidget);
    // expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('rejected credentials stay on login with an error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(RejectingRepository()),
        ],
        child: const DealerApp(),
      ),
    );
    await submitLogin(tester);
    expect(find.text('Wrong username or password.'), findsOneWidget);
    expect(find.text('Dealer login'), findsOneWidget);
  });

  // testWidgets('password can be shown and hidden', (tester) async {
  //   await tester.pumpWidget(const ProviderScope(child: DealerApp()));
  //   bool hidden() => tester
  //       .widget<TextField>(find.widgetWithText(TextField, 'Password'))
  //       .obscureText;
  //   expect(hidden(), isTrue);
  //   await tester.tap(find.byTooltip('Show password'));
  //   await tester.pump();
  //   expect(hidden(), isFalse);
  // });

  testWidgets('correct code opens the dashboard, then log out', (tester) async {
    await openOtp(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    // expect(find.text('Welcome, dealer1'), findsOneWidget);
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

  testWidgets('back returns to the login screen keeping the mobile number', (
    tester,
  ) async {
    await openOtp(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('01712345678'), findsOneWidget);
    // expect(find.text('dealer1'), findsOneWidget);
    // expect(
    //   tester.widget<TextFormField>(field('Password')).controller!.text,
    //   isEmpty,
    // );
  });
}
