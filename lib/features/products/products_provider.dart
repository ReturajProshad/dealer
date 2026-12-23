import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/dealer_repository.dart';

final productsProvider = FutureProvider.autoDispose<List<Product>>(
  (ref) => ref.watch(dealerRepositoryProvider).fetchProducts(),
  // The screens have their own retry button.
  retry: (_, _) => null,
);

/// Maps product ids to quantities. The dashboard keeps it alive, so it is
/// emptied on log out.
final cartProvider =
    NotifierProvider.autoDispose<CartController, Map<String, int>>(
      CartController.new,
    );

class CartController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void add(Product product) => _set(product, 1);

  void remove(Product product) => _set(product, -1);

  void clear() => state = const {};

  void _set(Product product, int change) {
    final quantity = (state[product.id] ?? 0) + change;
    state = {...state, product.id: quantity}..removeWhere((_, q) => q <= 0);
  }
}
