import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../products/product_results.dart';
import '../products/product_search_field.dart';
import '../products/product_tile.dart';
import '../products/products_provider.dart';
import 'cart_screen.dart';

/// Step 1 of an order: pick products. Step 2 is [CartScreen].
class PlaceOrderScreen extends ConsumerStatefulWidget {
  const PlaceOrderScreen({super.key});

  @override
  ConsumerState<PlaceOrderScreen> createState() => _PlaceOrderScreenState();
}

class _PlaceOrderScreenState extends ConsumerState<PlaceOrderScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openCart() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const CartScreen(fromProducts: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(cartLinesProvider);
    final itemCount = ref.watch(cartItemCountProvider);
    final query = _search.text.trim();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Place order'),
        actions: [
          IconButton(
            tooltip: 'Open cart',
            onPressed: _openCart,
            icon: Badge.count(
              count: itemCount,
              isLabelVisible: itemCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: ProductSearchField(
                  controller: _search,
                  onChanged: () => setState(() {}),
                  onClear: () => setState(_search.clear),
                ),
              ),
              Expanded(
                child: query.isNotEmpty
                    ? ProductResults(query)
                    : ProductsLoader(
                        builder: (products) => ListView.separated(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: products.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) => ProductTile(products[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : Material(
              color: theme.colorScheme.surfaceContainer,
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 688),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plural(itemCount, 'item'),
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                formatMoney(lines.total),
                                style: theme.textTheme.titleLarge,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 52),
                          ),
                          onPressed: _openCart,
                          icon: const Icon(Icons.shopping_cart_checkout),
                          label: const Text('Go to cart'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
