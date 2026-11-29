import 'package:flutter/material.dart';
import '../../core/services/admin_service.dart';
import '../florist/screens/florist_inventory_screen.dart';
import 'admin_widgets.dart';
import 'admin_layout.dart';
import 'admin_navigation_scope.dart';
import '../../core/theme/app_colors.dart';

class AdminInventoryAlerts extends StatefulWidget {
  const AdminInventoryAlerts({super.key});
  @override
  State<AdminInventoryAlerts> createState() => _AdminInventoryAlertsState();
}

class _AdminInventoryAlertsState extends State<AdminInventoryAlerts> {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AdminSectionScope.contains(context)
        ? null
        : AppBar(title: const Text('Flower stock alerts')),
    body: AdminLoad(
      recordsKey: 'flowers',
      loadPage: (cursor) =>
          AdminService().call('adminInventoryAlerts', {'after': ?cursor}),
      builder: (data, refresh) => AdminPage(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            AdminHeading(
              title: 'Stock alerts',
              subtitle:
                  'Available stems exclude reservations. Negative balances need restocking.',
              actions: [
                FilledButton.icon(
                  onPressed: () =>
                      openAdminPage(context, const FloristInventoryScreen()),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Manage flower inventory'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if ((data['flowers'] as List).isEmpty)
              const AdminEmpty(
                'No stock alerts.',
                icon: Icons.inventory_2_outlined,
              ),
            for (final flower in data['flowers'] as List)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${flower['name']}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AdminBadge(
                            '${(flower['stock'] as num) - (flower['reserved'] as num)} stems available',
                            color:
                                (flower['stock'] as num) <=
                                    (flower['reserved'] as num)
                                ? AppColors.statusLowStock
                                : AppColors.statusPreparing,
                          ),
                          Text('${flower['stock']} on hand'),
                          Text('${flower['reserved']} reserved'),
                          TextButton(
                            onPressed: () => openAdminPage(
                              context,
                              FloristInventoryScreen(
                                flowerId: flower['id'] as String,
                              ),
                            ),
                            child: const Text('View flower'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
