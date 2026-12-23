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
    await tester.enterText(find.byType(TextField), 'signal red');
    await tester.pumpAndSettle();
    expect(find.byType(ProductTile), findsOneWidget);
    await tester.tap(find.byTooltip('Add Gloss Enamel Signal Red to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add one Gloss Enamel Signal Red'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review order · 2 items'));
    await tester.pumpAndSettle();
    expect(find.text('Tk 4,800'), findsOneWidget);
    // Cart items come first.
    expect(
      tester.widget<ProductTile>(find.byType(ProductTile).first).product.name,
      'Gloss Enamel Signal Red',
    );
    await tester.tap(find.text('Confirm order'));
    await tester.pumpAndSettle();
    expect(find.text('Order placed'), findsOneWidget);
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
    await tester.enterText(find.byType(TextField), 'primar');
    await tester.pumpAndSettle();
    expect(find.textContaining('Showing similar products'), findsOneWidget);
    expect(find.text('Wall Primer White'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No products found'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Available credit'), findsOneWidget);
  });

  testWidgets('an order over the available credit is blocked', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Exterior Emulsion Sky Blue to cart'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 34; i++) {
      await tester.tap(find.byTooltip('Add one Exterior Emulsion Sky Blue'));
      await tester.pump();
    }
    expect(find.textContaining('Over your available credit'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Confirm order');
    expect(tester.widget<FilledButton>(confirm).enabled, isFalse);
  });
}
