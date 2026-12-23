import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../dashboard/dealer_repository.dart';
import 'products_provider.dart';

/// A product with its shade, price and cart controls.
class ProductTile extends ConsumerWidget {
  const ProductTile(this.product, {super.key, this.enabled = true});

  final Product product;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final quantity = ref.watch(cartProvider.select((c) => c[product.id] ?? 0));
    final cart = ref.read(cartProvider.notifier);

    void add() {
      // Hide the keyboard so the review button becomes visible.
      FocusManager.instance.primaryFocus?.unfocus();
      cart.add(product);
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Color(product.shade),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.outlineVariant),
        ),
      ),
      title: Text(product.name),
      subtitle: Text('${formatMoney(product.price)} · ${product.pack}'),
      trailing: quantity == 0
          ? Tooltip(
              message: 'Add ${product.name} to cart',
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: enabled ? add : null,
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: const Text('Add'),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Remove one ${product.name}',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: enabled ? () => cart.remove(product) : null,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 24),
                  child: Text('$quantity', textAlign: TextAlign.center),
                ),
                IconButton(
                  tooltip: 'Add one ${product.name}',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: enabled ? add : null,
                ),
              ],
            ),
    );
  }
}
