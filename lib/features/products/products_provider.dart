import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/dealer_repository.dart';

final productsProvider = FutureProvider.autoDispose<List<Product>>(
  (ref) => ref.watch(dealerRepositoryProvider).fetchProducts(),
  // The screens have their own retry button.
  retry: (_, _) => null,
);

/// The most of one product that can be ordered at once.
const maxQuantity = 9999;

/// Maps product ids to quantities. The dashboard keeps it alive, so it is
/// emptied on log out.
final cartProvider =
    NotifierProvider.autoDispose<CartController, Map<String, int>>(
      CartController.new,
    );

class CartController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void add(Product product) =>
      setQuantity(product, (state[product.id] ?? 0) + 1);

  void remove(Product product) =>
      setQuantity(product, (state[product.id] ?? 0) - 1);

  /// Zero removes the product.
  void setQuantity(Product product, int quantity) =>
      state = {...state, product.id: quantity.clamp(0, maxQuantity)}
        ..removeWhere((_, q) => q == 0);

  void clear() => state = const {};
}

final cartItemCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(cartProvider).values.fold(0, (sum, q) => sum + q),
);

typedef CartLine = ({Product product, int quantity});

extension CartLineAmount on CartLine {
  int get amount => product.price * quantity;
}

extension CartLinesTotal on List<CartLine> {
  int get total => fold(0, (sum, line) => sum + line.amount);
}

/// The cart with product details, in the order products were added. Empty until
/// the products have loaded.
final cartLinesProvider = Provider.autoDispose<List<CartLine>>((ref) {
  final products = {
    for (final p in ref.watch(productsProvider).value ?? const <Product>[])
      p.id: p,
  };
  return [
    for (final MapEntry(key: id, value: quantity)
        in ref.watch(cartProvider).entries)
      if (products[id] case final product?)
        (product: product, quantity: quantity),
  ];
});
