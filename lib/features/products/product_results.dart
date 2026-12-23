import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/message_view.dart';
import '../dashboard/dealer_repository.dart';
import 'product_search.dart';
import 'product_tile.dart';
import 'products_provider.dart';

/// Loads the products, then hands them to [builder]. Covers the loading,
/// offline and error states.
class ProductsLoader extends ConsumerWidget {
  const ProductsLoader({super.key, required this.builder});

  final Widget Function(List<Product> products) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(productsProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) {
            final offline = error is NoInternetException;
            return MessageView(
              icon: offline ? Icons.wifi_off : Icons.error_outline,
              title: offline
                  ? 'No internet connection'
                  : "Couldn't load products",
              message: offline
                  ? 'Connect to the internet to see products.'
                  : 'Something went wrong. Please try again.',
              onAction: () => ref.invalidate(productsProvider),
            );
          },
          data: builder,
        );
  }
}

/// Products matching [query], ready to add to the cart.
class ProductResults extends StatelessWidget {
  const ProductResults(this.query, {super.key});

  final String query;

  @override
  Widget build(BuildContext context) {
    return ProductsLoader(
      builder: (products) {
        final (products: results, :isExact) = searchProducts(products, query);
        if (results.isEmpty) {
          return MessageView(
            icon: Icons.search_off,
            title: 'No products found',
            message:
                'Nothing matches "$query". '
                'Try a type or shade, such as "enamel" or "blue".',
          );
        }
        return ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (!isExact)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'No exact match for "$query". Showing similar products.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            for (final product in results)
              ProductTile(product, key: ValueKey(product.id)),
          ],
        );
      },
    );
  }
}
