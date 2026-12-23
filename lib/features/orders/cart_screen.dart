import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/message_view.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_layout.dart';
import '../dashboard/dashboard_controller.dart';
import '../dashboard/dealer_repository.dart';
import '../products/product_results.dart';
import '../products/product_tile.dart';
import '../products/products_provider.dart';
import '../products/quantity_stepper.dart';
import 'order_draft.dart';
import 'place_order_screen.dart';

/// Step 2 of an order: check the lines, add delivery details and submit.
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key, this.fromProducts = false});

  /// Whether [PlaceOrderScreen] is right below this screen.
  final bool fromProducts;

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  // late final TextEditingController _reference;
  // late final TextEditingController _note;
  bool _isSubmitting = false;

  // @override
  // void initState() {
  //   super.initState();
  //   final details = ref.read(orderDetailsProvider);
  //   _reference = TextEditingController(text: details.reference);
  //   _note = TextEditingController(text: details.note);
  // }
  //
  // @override
  // void dispose() {
  //   _reference.dispose();
  //   _note.dispose();
  //   super.dispose();
  // }

  void _addProducts() {
    final navigator = Navigator.of(context);
    if (widget.fromProducts) {
      navigator.pop();
    } else {
      navigator.pushReplacement<void, void>(
        MaterialPageRoute(builder: (_) => const PlaceOrderScreen()),
      );
    }
  }

  // Future<void> _pickDate() async {
  //   final now = DateTime.now();
  //   final tomorrow = DateTime(now.year, now.month, now.day + 1);
  //   final date = await showDatePicker(
  //     context: context,
  //     initialDate: ref.read(orderDetailsProvider).deliveryDate ?? tomorrow,
  //     firstDate: tomorrow,
  //     lastDate: DateTime(now.year, now.month, now.day + 90),
  //     helpText: 'Requested delivery date',
  //   );
  //   if (date != null && mounted) {
  //     ref.read(orderDetailsProvider.notifier).setDeliveryDate(date);
  //   }
  // }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    String error;
    try {
      await ref.read(dealerRepositoryProvider).placeOrder({
        for (final line in ref.read(cartLinesProvider))
          line.product.id: line.quantity,
      }, ref.read(orderDetailsProvider));
      if (!mounted) return;
      ref.read(cartProvider.notifier).clear();
      ref.read(orderDetailsProvider.notifier).clear();
      ref.read(dashboardProvider.notifier).load();
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(
        const SnackBar(content: Text('Order submitted for approval')),
      );
      return;
    } on OrderException catch (e) {
      error = e.message;
    } on NoInternetException {
      error = 'No internet connection. Your order was not submitted.';
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = ref.watch(cartProvider.select((c) => c.isEmpty));
    return PopScope(
      // Leaving mid-request would hide whether the order went through.
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Cart')),
        body: isEmpty
            ? MessageView(
                icon: Icons.remove_shopping_cart_outlined,
                title: 'Your cart is empty',
                message: 'Add products to start an order.',
                actionLabel: 'Browse products',
                actionIcon: Icons.format_paint_outlined,
                onAction: _isSubmitting ? null : _addProducts,
              )
            : ProductsLoader(builder: (_) => _order()),
      ),
    );
  }

  Widget _order() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lines = ref.watch(cartLinesProvider);
    final itemCount = ref.watch(cartItemCountProvider);
    // final details = ref.watch(orderDetailsProvider);
    final dealerName = ref.watch(authProvider.select((s) => s.dealerName));
    final credit = ref.watch(
      dashboardProvider.select((s) => s.data?.availableCredit),
    );
    final total = lines.total;
    final overCredit = credit != null && total > credit;
    // final draft = ref.read(orderDetailsProvider.notifier);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (dealerName.isNotEmpty) ...[
                      Text(
                        'Ordering for $dealerName',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _Section(
                      title:
                          '${plural(lines.length, 'product')} · '
                          '${plural(itemCount, 'item')}',
                      action: TextButton.icon(
                        onPressed: _isSubmitting ? null : _addProducts,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add more'),
                      ),
                      children: [
                        for (final (i, line) in lines.indexed) ...[
                          if (i > 0) const Divider(height: 1),
                          _LineItem(
                            line,
                            key: ValueKey(line.product.id),
                            enabled: !_isSubmitting,
                          ),
                        ],
                      ],
                    ),
                    // const SizedBox(height: 16),
                    // _Section(
                    //   title: 'Delivery details (optional)',
                    //   children: [
                    //     ListTile(
                    //       contentPadding: EdgeInsets.zero,
                    //       enabled: !_isSubmitting,
                    //       leading: const Icon(Icons.event_outlined),
                    //       title: const Text('Requested delivery date'),
                    //       subtitle: Text(
                    //         details.deliveryDate == null
                    //             ? 'As soon as possible'
                    //             : formatDate(details.deliveryDate!),
                    //       ),
                    //       trailing: details.deliveryDate == null
                    //           ? const Icon(Icons.chevron_right)
                    //           : IconButton(
                    //               tooltip: 'Clear delivery date',
                    //               icon: const Icon(Icons.close),
                    //               onPressed: _isSubmitting
                    //                   ? null
                    //                   : () => draft.setDeliveryDate(null),
                    //             ),
                    //       onTap: _pickDate,
                    //     ),
                    //     const SizedBox(height: 8),
                    //     TextField(
                    //       controller: _reference,
                    //       enabled: !_isSubmitting,
                    //       maxLength: 30,
                    //       textInputAction: TextInputAction.next,
                    //       onChanged: draft.setReference,
                    //       decoration: const InputDecoration(
                    //         labelText: 'Your reference / PO number',
                    //         counterText: '',
                    //       ),
                    //     ),
                    //     const SizedBox(height: 12),
                    //     TextField(
                    //       controller: _note,
                    //       enabled: !_isSubmitting,
                    //       maxLength: 200,
                    //       minLines: 2,
                    //       maxLines: 4,
                    //       onChanged: draft.setNote,
                    //       decoration: const InputDecoration(
                    //         labelText: 'Note for this order',
                    //         alignLabelWithHint: true,
                    //         counterText: '',
                    //       ),
                    //     ),
                    //     const SizedBox(height: 12),
                    //   ],
                    // ),
                    if (credit != null) ...[
                      const SizedBox(height: 16),
                      _Section(
                        title: 'Credit check',
                        children: [
                          _AmountRow('Available credit', credit),
                          _AmountRow('This order', -total),
                          const Divider(height: 16),
                          _AmountRow(
                            'Credit after order',
                            credit - total,
                            isStrong: true,
                            color: overCredit ? colors.error : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Material(
              color: colors.surfaceContainer,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    _AmountRow('Order total', total, isStrong: true),
                    if (overCredit)
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: colors.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Over your available credit by '
                              '${formatMoney(total - credit)}. '
                              'Reduce the order to continue.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    LoadingButton(
                      label: 'Submit for approval',
                      isLoading: _isSubmitting,
                      onPressed: lines.isEmpty || overCredit ? null : _submit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.action});

  final String title;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleSmall),
                  ),
                  ?action,
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _LineItem extends ConsumerWidget {
  const _LineItem(this.line, {super.key, required this.enabled});

  final CartLine line;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final product = line.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              ShadeSwatch(product.shade),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: theme.textTheme.titleSmall),
                    Text(
                      '${formatMoney(product.price)} · ${product.pack}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove ${product.name} from cart',
                icon: const Icon(Icons.delete_outline),
                onPressed: enabled
                    ? () => ref
                          .read(cartProvider.notifier)
                          .setQuantity(product, 0)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              QuantityStepper(product, enabled: enabled),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  formatMoney(line.amount),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(
    this.label,
    this.amount, {
    this.isStrong = false,
    this.color,
  });

  final String label;
  final int amount;
  final bool isStrong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = (isStrong ? textTheme.titleMedium : textTheme.bodyMedium)
        ?.copyWith(color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatMoney(amount), style: style),
        ],
      ),
    );
  }
}
