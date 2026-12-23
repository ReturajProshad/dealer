import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../dashboard/dealer_repository.dart';
import 'products_provider.dart';
import 'quantity_stepper.dart';

/// A product with its shade, price and cart controls.
class ProductTile extends ConsumerWidget {
  const ProductTile(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCart = ref.watch(
      cartProvider.select((c) => c.containsKey(product.id)),
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ShadeSwatch(product.shade),
      title: Text(product.name),
      subtitle: Text('${formatMoney(product.price)} · ${product.pack}'),
      trailing: inCart
          ? QuantityStepper(product)
          : Tooltip(
              message: 'Add ${product.name} to cart',
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () {
                  // Hide the keyboard so the cart button becomes visible.
                  FocusManager.instance.primaryFocus?.unfocus();
                  ref.read(cartProvider.notifier).add(product);
                },
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: const Text('Add'),
              ),
            ),
    );
  }
}

/// Square sample of a paint shade, given as an ARGB colour.
class ShadeSwatch extends StatelessWidget {
  const ShadeSwatch(this.shade, {super.key});

  final int shade;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: Color(shade),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
  );
}
