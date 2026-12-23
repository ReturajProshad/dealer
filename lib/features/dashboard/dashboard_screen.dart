import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';

typedef DashboardStat = ({String label, String value, IconData icon});

/// Sample figures. Replace with a provider that loads real data.
final dashboardStatsProvider = Provider<List<DashboardStat>>(
  (ref) => const [
    (label: 'Orders today', value: '12', icon: Icons.receipt_long_outlined),
    (label: 'Pending', value: '5', icon: Icons.pending_actions_outlined),
    (label: 'Products', value: '148', icon: Icons.inventory_2_outlined),
    (label: 'Customers', value: '36', icon: Icons.people_outline),
  ],
);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (username, phone) = ref.watch(
      authProvider.select((s) => (s.username, s.phone)),
    );
    final stats = ref.watch(dashboardStatsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: ref.read(authProvider.notifier).signOut,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Welcome, $username', style: theme.textTheme.headlineSmall),
            Text('Signed in as $phone', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 24),
            Text('Overview (sample data)', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: MediaQuery.textScalerOf(context).scale(136),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              children: [for (final stat in stats) _StatCard(stat)],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.stat);

  final DashboardStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(stat.icon, color: theme.colorScheme.primary),
            const Spacer(),
            Text(stat.value, style: theme.textTheme.headlineSmall),
            Text(
              stat.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
