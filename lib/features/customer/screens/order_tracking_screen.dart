import 'package:bloom_and_bunch_kl/core/widgets/page_navigation.dart';
import '../../../core/widgets/retry_stream_builder.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/payment_modes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/malaysia_time.dart';
import '../../../core/utils/order_tracking_display.dart';
import '../../../core/services/order_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/widgets/delivery_progress.dart';
import '../../../core/constants/fulfillment_constants.dart';
import '../../support/order_support.dart';
import '../widgets/order_thumbnail.dart';
import '../widgets/order_payment_countdown.dart';
import '../widgets/order_tracking_progress.dart';
import 'payment_screen.dart';
import 'checkout_receipt_screen.dart';
import 'order_history_screen.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  final List<String> relatedOrderIds;
  final bool fromOrderHistory;
  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    this.relatedOrderIds = const [],
    this.fromOrderHistory = false,
  });
  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  bool _confirming = false;
  bool _paymentExpired = false, _leavingExpiredOrder = false;
  late final _missingOrderPayment = _checkMissingOrder();

  Future<bool> _checkMissingOrder() async {
    try {
      return (await PaymentService().check(widget.orderId)).status == 'expired';
    } catch (_) {
      return false;
    }
  }

  Widget _expiredOrder() {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current && !_leavingExpiredOrder) {
      _leavingExpiredOrder = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent == false) {
          _leavingExpiredOrder = false;
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment expired. Your unpaid order was removed.'),
          ),
        );
        final navigator = Navigator.of(context);
        if (widget.fromOrderHistory && navigator.canPop()) {
          navigator.pop();
        } else {
          navigator.pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const OrderHistoryScreen()),
          );
        }
      });
    }
    return const Center(child: Text('Payment expired'));
  }

  void _openPayment() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PaymentScreen(orderId: widget.orderId),
    ),
  );

  Future<void> _confirmReceived() async {
    if (_confirming) return;
    setState(() => _confirming = true);
    try {
      await OrderService().transition(widget.orderId, 'confirmReceived');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(OrderService.message(e))));
      }
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream = _watch();
  Stream<DocumentSnapshot<Map<String, dynamic>>> _watch() => FirebaseFirestore
      .instance
      .doc('orders/${widget.orderId}')
      .snapshots(includeMetadataChanges: true);
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.softBlushStart,
    appBar: AppBar(
      backgroundColor: AppColors.softBlushStart,
      leading: const PageBackButton(),
      centerTitle: false,
      title: const Text('Track order'),
    ),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, s) {
        if (_paymentExpired) return _expiredOrder();
        if (s.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load this order.'),
                OutlinedButton(
                  onPressed: () => setState(() => _stream = _watch()),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        if (!s.data!.exists) {
          if (s.data!.metadata.isFromCache) {
            return const Center(child: CircularProgressIndicator());
          }
          return FutureBuilder<bool>(
            future: _missingOrderPayment,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return snapshot.data == true
                  ? _expiredOrder()
                  : const Center(child: Text('Order not found.'));
            },
          );
        }
        final d = s.data!.data()!,
            status = OrderStatuses.normalize(
              (s.data!.data()!['orderStatus'] ?? 'Pending').toString(),
            );
        final onlinePayment = isOnlinePaymentMode(d['orderMode']);
        final paymentStatus = d['paymentStatus']?.toString();
        final stripePayment = isStripePaymentMode(d['orderMode']);
        final paymentDeadline = d['paymentExpiresAt'];
        final checkoutId = d['checkoutGroupId'];
        final id = widget.orderId;
        final orderLabel = trackingOrderNumber(
          d['orderNumber'] as String? ??
              '#${id.substring(0, id.length.clamp(0, 8)).toUpperCase()}',
        );
        final featuredBouquet = (d['items'] as List? ?? const [])
            .whereType<Map>()
            .where((item) => item['type'] != 'addon')
            .firstOrNull;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Order $orderLabel',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            OrderTrackingProgress(
              status: status,
              paymentStatus: paymentStatus,
              receiptConfirmed: d['customerAcceptedAt'] is Timestamp,
              fulfillmentType: d['fulfillmentType']?.toString(),
            ),
            if (status == OrderStatuses.awaitingConfirmation &&
                d['customerId'] == FirebaseAuth.instance.currentUser?.uid)
              ReceiptConfirmation(
                busy: _confirming,
                hasOpenIssue:
                    d['support'] is Map && d['support']['status'] == 'open',
                onConfirm: _confirmReceived,
              ),
            if (d['estimatedDispatchDate'] case final Object date)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Estimated dispatch: ${trackingDate(date)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            if (d['scheduledDeliveryDate'] case final Object date)
              Text('Requested delivery: ${trackingDate(date)}'),
            if (d['earlyDispatchDate'] case final Object date)
              Text('Early delivery arranged for ${trackingDate(date)}'),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('Delivering to'),
                subtitle: Text(
                  '${d['recipientName'] ?? ''}\n${trackingAddress((d['deliveryAddress'] ?? '').toString())}',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (featuredBouquet != null) ...[
                  OrderThumbnail(items: [featuredBouquet]),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (featuredBouquet?['name'] case final String name
                          when name.isNotEmpty)
                        Text(
                          name,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      Text(
                        'Total RM ${((d['totalAmount'] as num?) ?? 0).toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (onlinePayment &&
                paymentStatus != 'paid' &&
                paymentStatus != 'expired' &&
                status != OrderStatuses.cancelled &&
                d['customerId'] == FirebaseAuth.instance.currentUser?.uid) ...[
              const SizedBox(height: 12),
              if (stripePayment)
                OrderPaymentCountdown(
                  expiresAt: paymentDeadline is Timestamp
                      ? paymentDeadline.toDate()
                      : null,
                  checkPayment: () => PaymentService().check(id),
                  onPay: _openPayment,
                  onExpired: () => setState(() => _paymentExpired = true),
                )
              else
                FilledButton(
                  onPressed: _openPayment,
                  child: const Text('View payment / pay'),
                ),
            ],
            if (paymentStatus == 'paid' &&
                d['customerId'] == FirebaseAuth.instance.currentUser?.uid &&
                checkoutId is String) ...[
              const SizedBox(height: 12),
              ViewPaymentReceiptButton(
                checkoutId: checkoutId,
                orderMode: d['orderMode'],
              ),
            ],
            if (d['checkoutGroupId'] != null)
              RetryStreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                key: ValueKey(
                  'related-${d['customerId']}-${d['checkoutGroupId']}',
                ),
                watch: () => FirebaseFirestore.instance
                    .collection('orders')
                    .where('customerId', isEqualTo: d['customerId'])
                    .where('checkoutGroupId', isEqualTo: d['checkoutGroupId'])
                    .limit(2)
                    .snapshots(),
                builder: (context, group) => Column(
                  children: [
                    if (group.hasError)
                      const Text(
                        'Related deliveries could not be loaded. Reopen this order to retry.',
                      ),
                    for (final other
                        in group.data?.docs ??
                            <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                      if (other.id != widget.orderId)
                        TextButton(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderTrackingScreen(
                                orderId: other.id,
                                fromOrderHistory: widget.fromOrderHistory,
                              ),
                            ),
                          ),
                          child: Text(
                            'Track ${trackingOrderNumber(other.data()['orderNumber']?.toString() ?? 'your other delivery')} · ${other.data()['orderStatus']}',
                          ),
                        ),
                  ],
                ),
              ),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .doc('orders/${widget.orderId}')
                  .collection('events')
                  .orderBy('createdAt', descending: true)
                  .limit(20)
                  .snapshots(),
              builder: (context, events) {
                if (events.hasError) {
                  return const ListTile(
                    title: Text(
                      'Activity is unavailable. Try reopening this order.',
                    ),
                  );
                }
                if (!events.hasData) return const LinearProgressIndicator();
                if (events.data!.docs.isEmpty) {
                  return const ListTile(
                    title: Text('No activity recorded for this older order.'),
                  );
                }
                return Column(
                  children: [
                    for (final e in events.data!.docs)
                      ListTile(
                        title: Text(
                          OrderStatuses.label(
                            e.data()['status'].toString(),
                            receiptConfirmed:
                                d['customerAcceptedAt'] is Timestamp,
                          ),
                        ),
                        subtitle: Text(
                          e.data()['createdAt'] is Timestamp
                              ? malaysiaTime(
                                  (e.data()['createdAt'] as Timestamp).toDate(),
                                )
                              : 'Updating…',
                        ),
                      ),
                  ],
                );
              },
            ),
            OrderSupportPanel(orderId: widget.orderId, order: d),
          ],
        );
      },
    ),
  );
}
