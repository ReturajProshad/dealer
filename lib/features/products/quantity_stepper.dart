import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/dealer_repository.dart';
import 'products_provider.dart';

/// Minus, quantity and plus. Tapping the quantity lets the user type it, which
/// is quicker for large orders.
class QuantityStepper extends ConsumerWidget {
  const QuantityStepper(this.product, {super.key, this.enabled = true});

  final Product product;
  final bool enabled;

  Future<void> _edit(BuildContext context, WidgetRef ref, int current) async {
    final cart = ref.read(cartProvider.notifier);
    final quantity = await showDialog<int>(
      context: context,
      builder: (_) => _QuantityDialog(product: product, initial: current),
    );
    if (quantity != null && context.mounted) {
      cart.setQuantity(product, quantity);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(cartProvider.select((c) => c[product.id] ?? 0));
    final cart = ref.read(cartProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Remove one ${product.name}',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: enabled && quantity > 0
              ? () => cart.remove(product)
              : null,
        ),
        Tooltip(
          message: 'Edit quantity of ${product.name}',
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: enabled ? () => _edit(context, ref, quantity) : null,
            child: Text('$quantity'),
          ),
        ),
        IconButton(
          tooltip: 'Add one ${product.name}',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline),
          onPressed: enabled && quantity < maxQuantity
              ? () => cart.add(product)
              : null,
        ),
      ],
    );
  }
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.product, required this.initial});

  final Product product;
  final int initial;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final _controller = TextEditingController(text: '${widget.initial}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.initial}'.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // An empty field cancels rather than removing the product.
  void _save() => Navigator.of(context).pop(int.tryParse(_controller.text));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Quantity'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter('$maxQuantity'.length),
        ],
        decoration: InputDecoration(
          labelText: widget.product.name,
          helperText: widget.product.pack,
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Update')),
      ],
    );
  }
}
