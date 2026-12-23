import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/message_view.dart';
import '../auth/auth_controller.dart';
import '../orders/place_order_screen.dart';
import '../products/product_results.dart';
import '../products/products_provider.dart';
import 'dashboard_controller.dart';
import 'dashboard_skeleton.dart';
import 'dealer_repository.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(_search.clear);
  }

  Future<void> _refresh() {
    ref.invalidate(productsProvider);
    return ref.read(dashboardProvider.notifier).load();
  }

  Future<void> _placeOrder() async {
    final order = await Navigator.of(
      context,
    ).push<Order>(MaterialPageRoute(builder: (_) => const PlaceOrderScreen()));
    if (order == null || !mounted) return;
    _clearSearch();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Order placed')));
    ref.read(dashboardProvider.notifier).load();
  }

  @override
  Widget build(BuildContext context) {
    // final username = ref.watch(authProvider.select((s) => s.username));
    final (phone, dealerName) = ref.watch(
      authProvider.select((s) => (s.phone, s.dealerName)),
    );
    final state = ref.watch(dashboardProvider);
    final controller = ref.read(dashboardProvider.notifier);
    final isDemo = ref.watch(dealerRepositoryProvider) is FakeDealerRepository;
    final itemCount = ref.watch(
      cartProvider.select((c) => c.values.fold(0, (sum, q) => sum + q)),
    );
    // Load the products early so that search responds at once.
    ref.listen(productsProvider, (_, _) {});
    final query = _search.text.trim();
    final theme = Theme.of(context);

    final scaffold = Scaffold(
      appBar: AppBar(
        // Room for a long shop name on two lines.
        toolbarHeight: 80,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dealerName.isEmpty ? 'Dashboard' : dealerName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            Text(
              'Signed in as $phone',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          if (isDemo) const _PreviewMenu(),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: ref.read(authProvider.notifier).signOut,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: switch (state) {
            DashboardState(:final data?) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: _SearchField(
                    controller: _search,
                    onChanged: () => setState(() {}),
                    onClear: _clearSearch,
                  ),
                ),
                Expanded(
                  child: query.isEmpty
                      ? RefreshIndicator(
                          onRefresh: _refresh,
                          child: _DashboardContent(data: data, state: state),
                        )
                      : ProductResults(query),
                ),
              ],
            ),
            DashboardState(error: LoadError.noInternet) => MessageView(
              icon: Icons.wifi_off,
              title: 'No internet connection',
              message: 'Check your Wi-Fi or mobile data, then try again.',
              onRetry: controller.load,
            ),
            DashboardState(error: LoadError.other) => MessageView(
              icon: Icons.error_outline,
              title: "Couldn't load your dashboard",
              message: 'Something went wrong. Please try again.',
              onRetry: controller.load,
            ),
            _ => const DashboardSkeleton(),
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 688),
            child: FilledButton.icon(
              onPressed: state.data == null ? null : _placeOrder,
              icon: Icon(
                itemCount == 0
                    ? Icons.add_shopping_cart
                    : Icons.shopping_cart_checkout,
              ),
              label: Text(
                itemCount == 0
                    ? 'Place order'
                    : 'Review order · ${plural(itemCount, 'item')}',
              ),
            ),
          ),
        ),
      ),
    );

    // Back closes the search before leaving the app.
    return PopScope(
      canPop: query.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clearSearch();
      },
      child: scaffold,
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textInputAction: TextInputAction.search,
      autocorrect: false,
      decoration: InputDecoration(
        hintText: 'Search paints and shades',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: onClear,
              ),
        filled: true,
        fillColor: colors.surfaceContainerHigh,
        contentPadding: EdgeInsets.zero,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// Switches between the dashboard's states. Only shown with demo data.
class _PreviewMenu extends ConsumerWidget {
  const _PreviewMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    PopupMenuItem<void> item(
      String label,
      DemoScenario scenario, {
      bool keepData = false,
    }) => PopupMenuItem(
      onTap: () => ref
          .read(dashboardProvider.notifier)
          .preview(scenario, keepData: keepData),
      child: Text(label),
    );

    return PopupMenuButton<void>(
      tooltip: 'Preview states (demo)',
      icon: const Icon(Icons.visibility_outlined),
      itemBuilder: (_) => [
        item('Normal', DemoScenario.normal),
        item('Loading', DemoScenario.loading),
        item('Empty', DemoScenario.empty),
        item('No internet', DemoScenario.offline),
        item('No internet, saved data', DemoScenario.offline, keepData: true),
      ],
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data, required this.state});

  final DashboardData data;
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasOverdue = data.overdue > 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        if (state.error case final error?) ...[
          _StaleBanner(
            error: error,
            updatedAt: state.updatedAt!,
            isRetrying: state.isLoading,
          ),
          const SizedBox(height: 12),
        ],
        _CreditCard(data),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _AmountCard(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Outstanding balance',
                  amount: data.outstanding,
                  note: data.outstanding > 0
                      ? 'Total to pay'
                      : 'Nothing to pay',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AmountCard(
                  icon: hasOverdue
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  label: 'Overdue amount',
                  amount: data.overdue,
                  note: hasOverdue
                      ? '${plural(data.overdueInvoices, 'invoice')} past due'
                      : 'Nothing overdue',
                  background: hasOverdue ? colors.errorContainer : null,
                  foreground: hasOverdue ? colors.onErrorContainer : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Recent orders', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        if (data.recentOrders.isEmpty)
          const MessageView(
            icon: Icons.receipt_long_outlined,
            title: 'No orders yet',
            message: 'Tap "Place order" below to send your first order.',
          )
        else
          for (final (i, order) in data.recentOrders.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _OrderRow(order),
          ],
      ],
    );
  }
}

/// Shown above saved data when the latest refresh failed.
class _StaleBanner extends ConsumerWidget {
  const _StaleBanner({
    required this.error,
    required this.updatedAt,
    required this.isRetrying,
  });

  final LoadError error;
  final DateTime updatedAt;
  final bool isRetrying;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final offline = error == LoadError.noInternet;
    return Material(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(
              offline ? Icons.wifi_off : Icons.error_outline,
              color: colors.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${offline ? 'No internet' : "Couldn't refresh"}. '
                'Last updated ${formatDate(updatedAt)}, '
                '${formatTime(updatedAt)}.',
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
            TextButton(
              onPressed: isRetrying
                  ? null
                  : ref.read(dashboardProvider.notifier).load,
              child: Text(isRetrying ? 'Retrying…' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreditCard extends StatelessWidget {
  const _CreditCard(this.data);

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onCard = colors.onPrimaryContainer;
    final used = data.creditLimit == 0
        ? 0.0
        : (data.outstanding / data.creditLimit).clamp(0.0, 1.0);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available credit',
              style: theme.textTheme.titleSmall?.copyWith(color: onCard),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(data.availableCredit),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: onCard,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: used,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: colors.primary,
              backgroundColor: colors.primary.withValues(alpha: 0.2),
              semanticsLabel: 'Credit used',
            ),
            const SizedBox(height: 8),
            Text(
              '${(used * 100).round()}% used of '
              '${formatMoney(data.creditLimit)} limit',
              style: theme.textTheme.bodySmall?.copyWith(color: onCard),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.icon,
    required this.label,
    required this.amount,
    required this.note,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final String label;
  final int amount;
  final String note;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = foreground ?? colors.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: background ?? colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: muted),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(amount),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: foreground ?? colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              note,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow(this.order);

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final itemCount = order.items.fold(0, (sum, item) => sum + item.quantity);
    final (label, icon, color) = switch (order.status) {
      OrderStatus.pendingApproval => (
        'Pending approval',
        Icons.schedule,
        colors.tertiary,
      ),
      OrderStatus.inDelivery => (
        'In delivery',
        Icons.local_shipping_outlined,
        colors.secondary,
      ),
      OrderStatus.delivered => (
        'Delivered',
        Icons.check_circle_outline,
        colors.primary,
      ),
      OrderStatus.cancelled => (
        'Cancelled',
        Icons.cancel_outlined,
        colors.error,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.items.length == 1
                      ? order.items.first.name
                      : '${order.items.first.name} '
                            '+ ${order.items.length - 1} more',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatDate(order.date)} · '
                  '${plural(itemCount, 'item')}',
                  style: muted,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatMoney(order.total), style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 4),
                  Text(label, style: theme.textTheme.labelMedium),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
