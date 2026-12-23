import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dealer/core/format.dart';
import 'package:dealer/features/dashboard/dashboard_screen.dart';
import 'package:dealer/features/dashboard/dashboard_skeleton.dart';
import 'package:dealer/features/dashboard/dealer_repository.dart';
import 'package:dealer/features/products/product_tile.dart';

Future<void> openDashboard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dealerRepositoryProvider.overrideWith((ref) => FakeDealerRepository()),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    ),
  );
  await tester.pump();
  expect(find.byType(DashboardSkeleton), findsOneWidget);
  await tester.pumpAndSettle();
}

Future<void> preview(WidgetTester tester, String state) async {
  await tester.tap(find.byTooltip('Preview states (demo)'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(state));
  // Not pumpAndSettle: the loading state never settles.
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

bool canPlaceOrder(WidgetTester tester) => tester
    .widget<FilledButton>(
      find.ancestor(
        of: find.text('Place order'),
        matching: find.bySubtype<FilledButton>(),
      ),
    )
    .enabled;

void main() {
  test('formats money with lakh grouping', () {
    expect(formatMoney(0), 'Tk 0');
    expect(formatMoney(950), 'Tk 950');
    expect(formatMoney(42000), 'Tk 42,000');
    expect(formatMoney(342500), 'Tk 3,42,500');
    expect(formatMoney(12345678), 'Tk 1,23,45,678');
  });

  testWidgets('shows balances and recent orders with status', (tester) async {
    await openDashboard(tester);
    expect(find.text('Tk 3,42,500'), findsOneWidget);
    expect(find.text('Tk 1,57,500'), findsOneWidget);
    expect(find.text('Tk 42,000'), findsOneWidget);
    expect(find.text('2 invoices past due'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    for (final status in [
      'Pending approval',
      'In delivery',
      'Delivered',
      'Cancelled',
    ]) {
      expect(find.text(status), findsAtLeast(1));
    }
  });

  testWidgets('loading shows the shimmer and blocks ordering', (tester) async {
    await openDashboard(tester);
    await preview(tester, 'Loading');
    expect(find.byType(DashboardSkeleton), findsOneWidget);
    expect(canPlaceOrder(tester), isFalse);
  });

  testWidgets('a new dealer sees the empty state', (tester) async {
    await openDashboard(tester);
    await preview(tester, 'Empty');
    expect(find.text('No orders yet'), findsOneWidget);
    expect(find.text('Nothing overdue'), findsOneWidget);
    expect(canPlaceOrder(tester), isTrue);
  });

  testWidgets('no internet without data shows a full message', (tester) async {
    await openDashboard(tester);
    await preview(tester, 'No internet');
    expect(find.text('No internet connection'), findsOneWidget);
    expect(canPlaceOrder(tester), isFalse);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.byType(DashboardSkeleton), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);
  });

  testWidgets('no internet with saved data keeps it on screen', (tester) async {
    await openDashboard(tester);
    await preview(tester, 'No internet, saved data');
    expect(find.textContaining('No internet. Last updated'), findsOneWidget);
    expect(find.text('Tk 3,42,500'), findsOneWidget);
  });

  testWidgets('orders show product names instead of ids', (tester) async {
    await openDashboard(tester);
    expect(find.text('Exterior Emulsion Sky Blue + 1 more'), findsOneWidget);
    expect(find.textContaining('ORD-'), findsNothing);
  });

  testWidgets('search, add to cart and order', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'signal red');
    await tester.pumpAndSettle();
    expect(find.byType(ProductTile), findsOneWidget);
    await tester.tap(find.byTooltip('Add Gloss Enamel Signal Red to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add one Gloss Enamel Signal Red'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to cart'));
    await tester.pumpAndSettle();
    expect(find.text('1 product · 2 items'), findsOneWidget);
    expect(find.text('Tk 4,800'), findsAtLeast(2));
    expect(find.text('Tk 3,37,700'), findsOneWidget);
    await tester.tap(find.text('Submit for approval'));
    await tester.pumpAndSettle();
    expect(find.text('Order submitted for approval'), findsOneWidget);
    // The dashboard refreshes behind the snack bar.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Tk 3,37,700'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Place order'), findsOneWidget);
  });

  testWidgets('a misspelled search shows similar products', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'primar');
    await tester.pumpAndSettle();
    expect(find.textContaining('Showing similar products'), findsOneWidget);
    expect(find.text('Wall Primer White'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No products found'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductTile), findsAtLeast(2));
  });

  testWidgets('cart from the place order screen', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    // The app bar icon always opens the cart.
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
    await tester.tap(find.text('Browse products'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add Exterior Emulsion Sky Blue to cart'));
    await tester.tap(
      find.byTooltip('Add Exterior Emulsion Terracotta to cart'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tk 20,000'), findsOneWidget);
    await tester.tap(find.text('Go to cart'));
    await tester.pumpAndSettle();
    expect(find.text('2 products · 2 items'), findsOneWidget);

    await tester.tap(
      find.byTooltip('Remove Exterior Emulsion Terracotta from cart'),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 product · 1 item'), findsOneWidget);

    //   // Details survive going back for more products.
    //   final reference = find.widgetWithText(
    //     TextField,
    //     'Your reference / PO number',
    //   );
    //   await tester.ensureVisible(reference);
    //   await tester.enterText(reference, 'PO-77');
    //   await tester.ensureVisible(find.text('Add more'));
    //   await tester.pumpAndSettle();
    //   await tester.tap(find.text('Add more'));
    //   await tester.pumpAndSettle();
    //   await tester.tap(find.byTooltip('Open cart'));
    //   await tester.pumpAndSettle();
    //   expect(find.text('PO-77'), findsOneWidget);
  });

  // testWidgets('a delivery date can be picked and cleared', (tester) async {
  //   await openDashboard(tester);
  //   await tester.tap(find.text('Place order'));
  //   await tester.pumpAndSettle();
  //   await tester.tap(find.byTooltip('Add Exterior Emulsion Sky Blue to cart'));
  //   await tester.pumpAndSettle();
  //   await tester.tap(find.text('Go to cart'));
  //   await tester.pumpAndSettle();
  //   expect(find.text('As soon as possible'), findsOneWidget);
  //   await tester.tap(find.text('Requested delivery date'));
  //   await tester.pumpAndSettle();
  //   await tester.tap(find.text('OK'));
  //   await tester.pumpAndSettle();
  //   expect(find.text('As soon as possible'), findsNothing);
  //   await tester.tap(find.byTooltip('Clear delivery date'));
  //   await tester.pumpAndSettle();
  //   expect(find.text('As soon as possible'), findsOneWidget);
  // });

  testWidgets('an order over the available credit is blocked', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Exterior Emulsion Sky Blue to cart'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip('Edit quantity of Exterior Emulsion Sky Blue'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '35',
    );
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to cart'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Over your available credit'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Submit for approval');
    expect(tester.widget<FilledButton>(submit).enabled, isFalse);
  });
}
