import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/message_view.dart';
import '../auth/auth_layout.dart';
import '../dashboard/dashboard_controller.dart';
import '../dashboard/dealer_repository.dart';

final productsProvider = FutureProvider.autoDispose<List<Product>>(
  (ref) => ref.watch(dealerRepositoryProvider).fetchProducts(),
  // The screen has its own retry button.
  retry: (_, _) => null,
);

/// Pops with the new [Order] once it has been placed.
class PlaceOrderScreen extends ConsumerStatefulWidget {
  const PlaceOrderScreen({super.key});

  @override
  ConsumerState<PlaceOrderScreen> createState() => _PlaceOrderScreenState();
}

class _PlaceOrderScreenState extends ConsumerState<PlaceOrderScreen> {
  final _quantities = <String, int>{};
  bool _isSubmitting = false;

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    String error;
    try {
      final order = await ref
          .read(dealerRepositoryProvider)
          .placeOrder(Map.of(_quantities));
      if (mounted) Navigator.of(context).pop(order);
      return;
    } on OrderException catch (e) {
      error = e.message;
    } on NoInternetException {
      error = 'No internet connection. Your order was not placed.';
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  void _change(Product product, int by) => setState(() {
    _quantities[product.id] = (_quantities[product.id] ?? 0) + by;
  });

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return PopScope(
      // Leaving mid-request would hide whether the order went through.
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Place order')),
        body: products.when(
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
                  ? 'Connect to the internet to place an order.'
                  : 'Something went wrong. Please try again.',
              onRetry: () => ref.invalidate(productsProvider),
            );
          },
          data: _form,
        ),
      ),
    );
  }

  Widget _form(List<Product> products) {
    final theme = Theme.of(context);
    final credit = ref.watch(
      dashboardProvider.select((s) => s.data?.availableCredit),
    );
    final total = products.fold(
      0,
      (sum, p) => sum + p.price * (_quantities[p.id] ?? 0),
    );
    final overCredit = credit != null && total > credit;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: products.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => _productTile(products[i]),
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        formatMoney(total),
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  ),
                  if (credit != null) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        overCredit
                            ? 'Over your available credit of '
                                  '${formatMoney(credit)}'
                            : 'Available credit: ${formatMoney(credit)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: overCredit
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  LoadingButton(
                    label: 'Confirm order',
                    isLoading: _isSubmitting,
                    onPressed: total == 0 || overCredit ? null : _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productTile(Product product) {
    final quantity = _quantities[product.id] ?? 0;
    return ListTile(
      title: Text(product.name),
      subtitle: Text('${formatMoney(product.price)} per ${product.unit}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Remove one ${product.name}',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: quantity == 0 || _isSubmitting
                ? null
                : () => _change(product, -1),
          ),
          SizedBox(
            width: 32,
            child: Text('$quantity', textAlign: TextAlign.center),
          ),
          IconButton(
            tooltip: 'Add one ${product.name}',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _isSubmitting ? null : () => _change(product, 1),
          ),
        ],
      ),
    );
  }
}
