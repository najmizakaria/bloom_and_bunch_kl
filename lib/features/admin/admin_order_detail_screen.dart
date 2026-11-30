import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/constants/fulfillment_constants.dart';
import '../../core/constants/payment_modes.dart';
import '../../core/services/admin_service.dart';
import '../../core/services/order_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/malaysia_time.dart';
import '../../core/widgets/action_confirmation.dart';
import '../../core/widgets/firestore_page.dart';
import '../../models/order_model.dart';
import '../customer/screens/message_card_screen.dart';
import '../florist/screens/order_materials_panel.dart';
import '../support/order_rider_assignment.dart';
import '../support/order_support.dart';
import 'admin_dashboard_orders.dart';
import 'admin_layout.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  const AdminOrderDetailScreen({
    super.key,
    required this.orderId,
    this.orderStream,
  });
  final String orderId;
  final Stream<DocumentSnapshot<Map<String, dynamic>>>? orderStream;

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  bool _busy = false;
  late final _order =
      widget.orderStream ??
      FirebaseFirestore.instance.doc('orders/${widget.orderId}').snapshots();

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await adminAction(context, action);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm(
    String title,
    String message,
    String action,
    Future<void> Function() run,
  ) async {
    if (_busy) return;
    if (await confirmAction(
      context,
      title: title,
      message: message,
      action: action,
    )) {
      await _run(run);
    }
  }

  Future<void> _resolve(String label, Map<dynamic, dynamic> issue) async {
    final response = await requestIssueResolution(
      context,
      orderLabel: label,
      issue: issue,
    );
    if (response == null) return;
    await _run(() async {
      await AdminService().call('resolveOrderIssue', {
        'orderId': widget.orderId,
        'response': response,
      });
    });
  }

  Future<void> _verifyPayment() async {
    final result = await AdminService().call('adminCheckPayment', {
      'orderId': widget.orderId,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment status: ${paymentStatusLabel(result['status']?.toString() ?? '')}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order details')),
    body: AdminPage(
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _order,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Cannot load this order. Reopen it to retry.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!.data();
          if (data == null) {
            return const Center(child: Text('Order no longer exists.'));
          }
          return _details(
            context,
            OrderModel.fromMap(data, widget.orderId),
            data,
          );
        },
      ),
    ),
  );

  Widget _details(
    BuildContext context,
    OrderModel order,
    Map<String, dynamic> data,
  ) {
    final text = Theme.of(context).textTheme;
    final orderNumber = order.orderNumber?.trim() ?? '';
    final label = orderNumber.isEmpty ? 'this order' : 'Order $orderNumber';
    final amount = 'RM ${order.totalAmount.toStringAsFixed(2)}';
    final status = OrderStatuses.label(
      order.orderStatus,
      receiptConfirmed: order.receiptConfirmed,
    );
    final payment = paymentStatusLabel(
      order.paymentStatus,
      orderMode: order.orderMode,
    );
    final method = paymentMethodLabel(order.orderMode);
    final ready = order.orderStatus == OrderStatuses.readyForDelivery;
    final assigned = order.orderStatus == OrderStatuses.riderAssigned;
    final issue = data['support'] is Map ? data['support'] as Map : null;
    final feedback = data['feedback'] is Map ? data['feedback'] as Map : null;
    final paymentReference = data['paymentId']?.toString();
    final canPrepare = [
      OrderStatuses.awaitingPreparation,
      OrderStatuses.legacyPending,
    ].contains(order.orderStatus);
    final processing = order.orderStatus == OrderStatuses.processing;

    final delivery = _OrderSection(
      title: 'Customer & delivery',
      children: [
        Text(
          order.recipientName.isEmpty
              ? 'Recipient unavailable'
              : order.recipientName,
          style: text.titleSmall,
        ),
        if (order.recipientPhone.isNotEmpty)
          SelectableText(order.recipientPhone),
        if (order.deliveryAddress.isNotEmpty) ...[
          const SizedBox(height: 8),
          SelectableText(order.deliveryAddress),
        ],
        if (order.deliveryNote.isNotEmpty)
          Text('Delivery note: ${order.deliveryNote}'),
        if (order.scheduledDeliveryDate != null)
          Text('Requested delivery: ${order.scheduledDeliveryDate}'),
        const SizedBox(height: 8),
        Text(
          'Florist: ${data['floristName'] ?? (order.floristId == null ? 'Not assigned' : 'Assigned')}',
        ),
        if (!ready && !assigned)
          Text(
            'Rider: ${order.riderName.isNotEmpty ? order.riderName : (order.riderId == null ? 'Not assigned' : 'Assigned')}',
          ),
        if (ready || assigned) ...[
          const SizedBox(height: 12),
          OrderRiderAssignment(order: order),
        ],
      ],
    );

    final paymentDetails = _OrderSection(
      title: 'Payment',
      children: [
        Text(method, style: text.titleSmall),
        if (paymentReference?.isNotEmpty == true)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedAlignment: Alignment.centerLeft,
            title: const Text('Payment reference'),
            children: [SelectableText(paymentReference!)],
          ),
        if (isOnlinePaymentMode(order.orderMode)) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _confirm(
                    'Verify payment',
                    'Check the payment status for $label using $method.',
                    'Verify payment status',
                    _verifyPayment,
                  ),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Verify payment'),
          ),
        ],
        if (order.orderMode == 'manual' &&
            order.paymentStatus != 'paid' &&
            order.orderStatus != OrderStatuses.cancelled) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy
                ? null
                : () => _confirm(
                    'Record payment received',
                    'Confirm that the store received $amount for $label before recording the payment.',
                    'Record payment',
                    () async {
                      await AdminService().call('confirmManualPayment', {
                        'orderId': widget.orderId,
                      });
                    },
                  ),
            child: const Text('Record payment received'),
          ),
        ],
      ],
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Card(
          color: AdminTheme.panel,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminHeading(
                  title: orderNumber.isEmpty
                      ? 'Order number unavailable'
                      : label,
                  subtitle: FulfillmentTypes.customerLabel(
                    order.fulfillmentType,
                  ),
                  actions: [
                    Text(
                      amount,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (status.isNotEmpty)
                      AdminBadge(
                        status,
                        color: DashboardOrderStatus.fromOrder(data).color,
                      ),
                    Semantics(
                      label: 'Payment status',
                      child: AdminBadge(
                        payment,
                        color: order.paymentStatus == 'paid'
                            ? AppColors.statusReady
                            : AdminTheme.primary,
                      ),
                    ),
                  ],
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (canPrepare || processing) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!order.paymentOnHold)
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : () => _confirm(
                                  canPrepare
                                      ? 'Start preparation'
                                      : 'Mark ready to ship',
                                  canPrepare
                                      ? 'Mark $label as being prepared.'
                                      : 'Mark $label as packed and ready for rider collection.',
                                  canPrepare
                                      ? 'Start preparation'
                                      : 'Mark ready to ship',
                                  () => OrderService().transition(
                                    widget.orderId,
                                    canPrepare ? 'prepare' : 'ready',
                                  ),
                                ),
                          child: Text(
                            canPrepare
                                ? 'Start preparation'
                                : 'Mark ready to ship',
                          ),
                        ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.statusLowStock,
                        ),
                        onPressed: _busy
                            ? null
                            : () => _confirm(
                                'Cancel order',
                                'Cancel $label and update its fulfilment status.',
                                'Cancel this order',
                                () => OrderService().transition(
                                  widget.orderId,
                                  'cancel',
                                ),
                              ),
                        child: const Text('Cancel order'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 860 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.4) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  delivery,
                  const SizedBox(height: 16),
                  paymentDetails,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: delivery),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: paymentDetails),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _OrderSection(
          title: 'Items',
          children: [
            for (final item in order.items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${item['quantity'] ?? 1} × ${item['name'] ?? 'Bouquet'}',
                ),
                subtitle: Text(
                  [
                    FulfillmentTypes.customerLabel(
                      item['fulfillmentType']?.toString() ??
                          order.fulfillmentType,
                    ),
                    if ((item['cardNote'] ?? '').toString().isNotEmpty)
                      'Card: ${item['cardNote']}',
                  ].join('\n'),
                ),
              ),
            if (order.messageCard case final card?)
              MessageCardPreview(
                designName: card['designName'] as String,
                imageUrl: card['imageUrl'] as String? ?? '',
                message: card['message'] as String,
                senderName: card['senderName'] as String,
              ),
            OrderMaterialsPanel(order: order),
          ],
        ),
        const SizedBox(height: 16),
        _OrderTimeline(
          data: data,
          onOpen: () =>
              openAdminPage(context, _OrderEvents(orderId: widget.orderId)),
        ),
        if (issue != null) ...[
          const SizedBox(height: 16),
          _OrderSection(
            title: 'Support',
            children: [
              Text(
                issueReasons[issue['reason']] ?? 'Order issue',
                style: text.titleSmall,
              ),
              if ((issue['comment'] ?? '').toString().isNotEmpty)
                Text('${issue['comment']}'),
              Text('Response: ${issue['response'] ?? 'Awaiting response'}'),
              if (order.hasOpenIssue) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _resolve(
                          orderNumber.isEmpty
                              ? 'Order number unavailable'
                              : label,
                          issue,
                        ),
                  child: const Text('Respond and resolve'),
                ),
              ],
            ],
          ),
        ],
        if (feedback != null) ...[
          const SizedBox(height: 16),
          _OrderSection(
            title: 'Customer feedback',
            children: [
              Text('${feedback['rating']}/5'),
              Text('${feedback['comment'] ?? ''}'),
            ],
          ),
        ],
      ],
    );
  }
}

class _OrderSection extends StatelessWidget {
  const _OrderSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );
}

class _OrderTimeline extends StatelessWidget {
  const _OrderTimeline({required this.data, required this.onOpen});
  final Map<String, dynamic> data;
  final VoidCallback onOpen;

  static const _events = {
    'createdAt': 'Order placed',
    'paidAt': 'Payment received',
    'preparationStartedAt': 'Preparation started',
    'readyAt': 'Ready to ship',
    'assignedAt': 'Rider assigned',
    'acceptedAt': 'Rider accepted',
    'collectedAt': 'Collected by rider',
    'deliveredAt': 'Rider marked delivered',
    'customerAcceptedAt': 'Customer confirmed receipt',
    'cancelledAt': 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    final recorded = [
      for (final entry in _events.entries)
        if (data[entry.key] case final Timestamp time)
          (
            label:
                entry.key == 'paidAt' && isSandboxPaymentMode(data['orderMode'])
                ? 'Checkout complete'
                : entry.value,
            time: time,
          ),
    ]..sort((a, b) => a.time.compareTo(b.time));
    return _OrderSection(
      title: 'Order timeline',
      children: [
        if (recorded.isEmpty)
          const Text('No delivery or payment events recorded yet.'),
        for (final event in recorded)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.check_circle_outline,
              color: AppColors.statusReady,
              size: 20,
            ),
            title: Text(event.label),
            subtitle: Text(malaysiaTime(event.time.toDate())),
          ),
        TextButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.history),
          label: const Text('View order event history'),
        ),
      ],
    );
  }
}

class _OrderEvents extends StatelessWidget {
  const _OrderEvents({required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order event history')),
    body: FirestorePage(
      query: FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .collection('events')
          .orderBy('createdAt', descending: true),
      emptyMessage: 'No recorded events.',
      builder: (context, docs) => ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: docs
            .map(
              (d) => ListTile(
                title: Text('${d.data()['status']}'),
                subtitle: Text(
                  d.data()['createdAt'] is Timestamp
                      ? malaysiaTime(
                          (d.data()['createdAt'] as Timestamp).toDate(),
                        )
                      : 'Time not recorded',
                ),
              ),
            )
            .toList(),
      ),
    ),
  );
}
