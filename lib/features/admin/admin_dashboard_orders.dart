import 'package:flutter/material.dart';

import '../../core/constants/fulfillment_constants.dart';
import '../../core/theme/app_colors.dart';
import 'admin_layout.dart';
import 'admin_theme.dart';

enum DashboardOrderStatus {
  awaitingPreparation(
    'Awaiting preparation',
    Icons.spa_outlined,
    AppColors.statusPreparing,
  ),
  preparation('In preparation', Icons.spa_outlined, AppColors.statusPreparing),
  ready('Ready to ship', Icons.inventory_2_outlined, AppColors.statusReady),
  assigned('Rider assigned', Icons.two_wheeler_outlined, AppColors.statusNew),
  delivering(
    'Out for delivery',
    Icons.local_shipping_outlined,
    AppColors.statusNew,
  ),
  confirmation(
    'Awaiting customer confirmation',
    Icons.how_to_reg_outlined,
    AdminTheme.primary,
  ),
  completed('Completed', Icons.task_alt, AppColors.statusReady),
  delivered('Delivered', Icons.task_alt, AppColors.statusReady),
  pendingPayment(
    'Payment pending',
    Icons.pending_actions_outlined,
    AppColors.statusPreparing,
  ),
  expired(
    'Payment expired',
    Icons.timer_off_outlined,
    AppColors.statusLowStock,
  ),
  cancelled('Cancelled', Icons.cancel_outlined, AppColors.statusLowStock),
  paymentReview(
    'Payment needs review',
    Icons.flag_outlined,
    AppColors.statusPreparing,
  ),
  unknown('Status unavailable', Icons.help_outline, AdminTheme.muted);

  const DashboardOrderStatus(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static DashboardOrderStatus fromOrder(Map<String, dynamic> order) {
    final status = OrderStatuses.normalize(
      order['orderStatus'] as String? ?? '',
    );
    final payment = order['paymentStatus'];
    if (payment == 'expired') return expired;
    if (status == OrderStatuses.cancelled) return cancelled;
    if (payment == 'needs_review') return paymentReview;
    if (payment == 'pending') return pendingPayment;
    return switch (status) {
      OrderStatuses.awaitingPreparation => awaitingPreparation,
      OrderStatuses.processing => preparation,
      OrderStatuses.readyForDelivery => ready,
      OrderStatuses.riderAssigned => assigned,
      OrderStatuses.outForDelivery => delivering,
      OrderStatuses.awaitingConfirmation => confirmation,
      OrderStatuses.completed => completed,
      OrderStatuses.delivered => delivered,
      _ => unknown,
    };
  }
}

class DashboardRecentOrders extends StatelessWidget {
  const DashboardRecentOrders({
    super.key,
    required this.orders,
    required this.onOpen,
  });

  final List<Map<String, dynamic>> orders;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: orders.isEmpty
        ? const Padding(
            padding: EdgeInsets.all(20),
            child: Text('No recent orders yet.'),
          )
        : LayoutBuilder(
            builder: (context, box) {
              final useColumns =
                  box.maxWidth >= 640 &&
                  MediaQuery.textScalerOf(context).scale(1) <= 1.4;
              final headingStyle = Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
              return Column(
                children: [
                  if (useColumns)
                    ColoredBox(
                      color: AdminTheme.background,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: _RecentOrderColumns(
                          number: Text('Order', style: headingStyle),
                          recipient: Text('Recipient', style: headingStyle),
                          status: Text('Status', style: headingStyle),
                          trailing: const SizedBox(width: 20),
                        ),
                      ),
                    ),
                  for (final (index, order) in orders.indexed) ...[
                    if (useColumns || index > 0) const Divider(height: 1),
                    _RecentOrderRow(
                      order: order,
                      useColumns: useColumns,
                      onOpen: onOpen,
                    ),
                  ],
                ],
              );
            },
          ),
  );
}

class _RecentOrderRow extends StatelessWidget {
  const _RecentOrderRow({
    required this.order,
    required this.useColumns,
    required this.onOpen,
  });

  final Map<String, dynamic> order;
  final bool useColumns;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final id = order['id'] as String;
    final label = order['orderNumber'] as String?;
    final name = order['recipientName'] as String?;
    final status = DashboardOrderStatus.fromOrder(order);
    final text = Theme.of(context).textTheme;
    final number = Text(
      label == null || label.isEmpty ? id : label,
      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
    final recipient = Text(
      name == null || name.trim().isEmpty ? 'Recipient unavailable' : name,
      style: text.bodyMedium?.copyWith(color: AdminTheme.muted),
    );
    final badge = AdminBadge(status.label, color: status.color);
    const arrow = Icon(Icons.chevron_right, size: 20, color: AdminTheme.muted);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => onOpen(id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: useColumns
              ? _RecentOrderColumns(
                  number: number,
                  recipient: recipient,
                  status: badge,
                  trailing: arrow,
                )
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          number,
                          const SizedBox(height: 2),
                          recipient,
                          const SizedBox(height: 8),
                          badge,
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    arrow,
                  ],
                ),
        ),
      ),
    );
  }
}

class _RecentOrderColumns extends StatelessWidget {
  const _RecentOrderColumns({
    required this.number,
    required this.recipient,
    required this.status,
    required this.trailing,
  });

  final Widget number, recipient, status, trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: number),
      const SizedBox(width: 16),
      Expanded(flex: 2, child: recipient),
      const SizedBox(width: 16),
      Expanded(
        flex: 2,
        child: Align(alignment: Alignment.centerLeft, child: status),
      ),
      const SizedBox(width: 16),
      trailing,
    ],
  );
}
