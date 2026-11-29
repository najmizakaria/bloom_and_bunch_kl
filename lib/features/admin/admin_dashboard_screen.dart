import 'package:flutter/material.dart';
import '../../core/constants/fulfillment_constants.dart';
import '../../core/constants/payment_modes.dart';
import '../../core/services/admin_service.dart';
import 'admin_shell.dart';
import '../../core/utils/malaysia_time.dart';
import '../florist/screens/florist_products_screen.dart';
import '../support/store_operations_screen.dart';
import 'admin_dashboard_orders.dart';
import 'admin_order_detail_screen.dart';
import 'admin_widgets.dart';
import 'admin_orders_screen.dart';
import 'admin_riders_screen.dart';

import 'admin_inventory_alerts.dart';
import 'admin_layout.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => const AdminShell();
}

class AdminOverview extends StatelessWidget {
  const AdminOverview({super.key, this.summaryLoader});
  final Future<Map<String, dynamic>> Function()? summaryLoader;
  @override
  Widget build(BuildContext context) => AdminLoad(
    poll: true,
    load: summaryLoader ?? () => AdminService().call('adminSummary'),
    builder: (data, refresh) {
      String amount(String key) =>
          'RM ${((data[key] as num? ?? 0) / 100).toStringAsFixed(2)}';
      String count(String key) => '${data[key] ?? 0}';
      final now = DateTime.now().toUtc().add(const Duration(hours: 8));
      final today = DateTime(now.year, now.month, now.day);
      final month = DateTimeRange(
        start: DateTime(now.year, now.month),
        end: today,
      );
      void orders({
        String? status,
        String? payment,
        String? mode,
        DateTimeRange? dates,
        String dateField = 'createdAt',
      }) => openAdminPage(
        context,
        AdminOrdersScreen(
          initialStatus: status,
          initialPayment: payment,
          initialMode: mode,
          initialDates: dates,
          initialDateField: dateField,
        ),
      );
      Widget sectionTitle(String title) => Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      const stages = [
        (DashboardOrderStatus.preparation, 'preparation', 'preparation'),
        (DashboardOrderStatus.ready, 'ready', OrderStatuses.readyForDelivery),
        (
          DashboardOrderStatus.assigned,
          'assigned',
          OrderStatuses.riderAssigned,
        ),
        (
          DashboardOrderStatus.delivering,
          'delivering',
          OrderStatuses.outForDelivery,
        ),
        (
          DashboardOrderStatus.confirmation,
          'confirmation',
          OrderStatuses.awaitingConfirmation,
        ),
        (DashboardOrderStatus.completed, 'completed', OrderStatuses.completed),
      ];
      return AdminPage(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            AdminHeading(
              title: 'Dashboard',
              subtitle:
                  'Updated ${malaysiaTime(DateTime.fromMillisecondsSinceEpoch((data['generatedAt'] as num? ?? 0).toInt()))}. Refreshes every 30 seconds.',
              actions: [
                TextButton.icon(
                  onPressed: refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            sectionTitle('Payments'),
            const SizedBox(height: 12),
            AdminMetricGrid(
              metrics: [
                AdminMetric(
                  'Live payments this month',
                  amount('liveStripePaidSen'),
                  () => orders(
                    payment: 'paid',
                    mode: stripeLiveMode,
                    dates: month,
                    dateField: 'paidAt',
                  ),
                  icon: Icons.payments_outlined,
                ),
                AdminMetric(
                  'Demo payments this month',
                  amount('sandboxPaidSen'),
                  () => orders(
                    payment: 'paid',
                    mode: 'sandbox',
                    dates: month,
                    dateField: 'paidAt',
                  ),
                  icon: Icons.science_outlined,
                ),
                AdminMetric(
                  DashboardOrderStatus.pendingPayment.label,
                  count('payments'),
                  () => orders(payment: 'pending'),
                  icon: DashboardOrderStatus.pendingPayment.icon,
                  color: DashboardOrderStatus.pendingPayment.color,
                ),
              ],
            ),
            const SizedBox(height: 24),
            sectionTitle('Order tracking'),
            const SizedBox(height: 12),
            AdminMetricGrid(
              maxColumns: stages.length,
              metrics: [
                for (final (stage, key, filter) in stages)
                  AdminMetric(
                    stage.label,
                    count(key),
                    () => orders(status: filter),
                    icon: stage.icon,
                    color: stage.color,
                  ),
              ],
            ),
            const SizedBox(height: 24),
            AdminHeading(
              title: 'Recent orders',
              actions: [
                TextButton.icon(
                  onPressed: () => orders(),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('View all orders'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DashboardRecentOrders(
              orders: [
                for (final order in data['recentOrders'] as List? ?? [])
                  Map<String, dynamic>.from(order as Map),
              ],
              onOpen: (id) =>
                  openAdminPage(context, AdminOrderDetailScreen(orderId: id)),
            ),
            const SizedBox(height: 24),
            sectionTitle('Store operations'),
            const SizedBox(height: 12),
            AdminMetricGrid(
              metrics: [
                AdminMetric(
                  'Orders created this month',
                  count('monthOrders'),
                  () => orders(dates: month),
                  icon: Icons.receipt_long_outlined,
                ),
                AdminMetric(
                  'Open support issues',
                  count('issues'),
                  () => openAdminPage(context, const StoreOperationsScreen()),
                  icon: Icons.support_agent,
                ),
                AdminMetric(
                  'Pending rider applications',
                  count('applications'),
                  () => openAdminPage(
                    context,
                    const AdminRidersScreen(standalone: true, initialTab: 1),
                  ),
                  icon: Icons.person_add_alt_1_outlined,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      openAdminPage(context, const FloristProductsScreen()),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Shared inventory'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      openAdminPage(context, const AdminInventoryAlerts()),
                  icon: const Icon(Icons.warning_amber_outlined),
                  label: const Text('Review stock alerts'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      openAdminPage(context, const StoreOperationsScreen()),
                  icon: const Icon(Icons.support_agent),
                  label: const Text('Support and feedback'),
                ),
              ],
            ),
            if ((data['legacyProducts'] as num? ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '${data['legacyProducts']} legacy product records exist. They are preserved and excluded from live stock; review them before any migration.',
                ),
              ),
          ],
        ),
      );
    },
  );
}
