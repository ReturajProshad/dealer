import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../auth/auth_layout.dart';
import '../dashboard/dashboard_controller.dart';
import '../dashboard/dealer_repository.dart';
import '../products/product_results.dart';
import '../products/product_tile.dart';
import '../products/products_provider.dart';

/// Pops with the new [Order] once it has been placed.
class PlaceOrderScreen extends ConsumerStatefulWidget {
  const PlaceOrderScreen({super.key});

  @override
  ConsumerState<PlaceOrderScreen> createState() => _PlaceOrderScreenState();
}

class _PlaceOrderScreenState extends ConsumerState<PlaceOrderScreen> {
  /// Listed first. Fixed on opening so rows don't jump while editing.
  late final Set<String> _initialCart;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _initialCart = ref.read(cartProvider).keys.toSet();
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    String error;
    try {
      final order = await ref
          .read(dealerRepositoryProvider)
          .placeOrder(ref.read(cartProvider));
      if (!mounted) return;
      ref.read(cartProvider.notifier).clear();
      Navigator.of(context).pop(order);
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Leaving mid-request would hide whether the order went through.
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Place order')),
        body: ProductsLoader(builder: _form),
      ),
    );
  }

  Widget _form(List<Product> products) {
    final theme = Theme.of(context);
    final cart = ref.watch(cartProvider);
    final credit = ref.watch(
      dashboardProvider.select((s) => s.data?.availableCredit),
    );
    final total = products.fold(
      0,
      (sum, p) => sum + p.price * (cart[p.id] ?? 0),
    );
    final overCredit = credit != null && total > credit;
    final sorted = [
      ...products.where((p) => _initialCart.contains(p.id)),
      ...products.where((p) => !_initialCart.contains(p.id)),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: sorted.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) =>
                    ProductTile(sorted[i], enabled: !_isSubmitting),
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
}
