import 'package:bloom_and_bunch_kl/core/widgets/page_navigation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import '../../core/constants/payment_modes.dart';
import '../../core/services/order_service.dart';
import 'order_support.dart';
import '../../core/widgets/firestore_page.dart';
import '../admin/admin_navigation_scope.dart';
import '../admin/admin_layout.dart';

class StoreOperationsScreen extends StatefulWidget {
  const StoreOperationsScreen({super.key});
  @override
  State<StoreOperationsScreen> createState() => _StoreOperationsScreenState();
}

class _StoreOperationsScreenState extends State<StoreOperationsScreen> {
  String _view = 'Issues';
  final Set<String> _busy = {};
  Query<Map<String, dynamic>> _query() {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection(
      'orders',
    );
    q = switch (_view) {
      'Issues' => q.where('support.status', isEqualTo: 'open'),
      'Awaiting rider' => q.where(
        'orderStatus',
        isEqualTo: 'Ready for Delivery',
      ),
      'Payments' => q.where('paymentStatus', isEqualTo: 'pending'),
      _ => q.where('feedback.rating', isGreaterThanOrEqualTo: 1),
    };
    return _view == 'Feedback'
        ? q.orderBy('feedback.rating')
        : q.orderBy(FieldPath.documentId);
  }

  Future<void> _action(
    String id,
    String callable,
    Map<String, dynamic> data,
  ) async {
    setState(() => _busy.add(id));
    try {
      await FirebaseFunctions.instanceFor(
        region: 'asia-southeast1',
      ).httpsCallable(callable).call({'orderId': id, ...data});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(OrderService.message(e))));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _resolve(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data();
    final response = await requestIssueResolution(
      context,
      orderLabel: _orderLabel(doc),
      issue: data['support'] as Map,
    );
    if (response != null && mounted) {
      await _action(doc.id, 'resolveOrderIssue', {'response': response});
    }
  }

  String _orderLabel(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
      'Order ${doc.data()['orderNumber'] ?? doc.id.substring(0, doc.id.length.clamp(0, 8))}';

  Future<void> _payment(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirm payment received?'),
        content: const Text(
          'Only confirm after checking the actual payment. This records receipt; it does not charge the customer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Payment received'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _action(id, 'confirmManualPayment', {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final embedded = AdminSectionScope.contains(context);
    final queues = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (embedded) const AdminHeading(title: 'Support & feedback'),
        Padding(
          padding: embedded
              ? const EdgeInsets.symmetric(vertical: 16)
              : const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: embedded ? 320 : double.infinity,
              ),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _view,
                decoration: const InputDecoration(labelText: 'Work queue'),
                items: ['Issues', 'Awaiting rider', 'Payments', 'Feedback']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _view = v!;
                }),
              ),
            ),
          ),
        ),
        Expanded(
          child: FirestorePage(
            key: ValueKey(_view),
            query: _query(),
            emptyMessage: 'No orders in this queue.',
            builder: (context, docs) {
              final rated = docs
                  .where((d) => d.data()['feedback'] is Map)
                  .toList();
              final satisfied = rated
                  .where((d) => (d.data()['feedback']['rating'] as num) >= 4)
                  .length;
              return ListView(
                padding: embedded
                    ? const EdgeInsets.only(bottom: 72)
                    : const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  if (_view == 'Feedback')
                    Text(
                      'Loaded responses: ${rated.length}. Satisfied: $satisfied/${rated.length}. This is a response sample, not all customers.',
                    ),
                  for (final doc in docs)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _orderLabel(doc),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${doc.data()['orderStatus']} · RM ${((doc.data()['totalAmount'] as num?) ?? 0).toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 8),
                            if (_view == 'Issues') ...[
                              Text(
                                issueReasons[doc.data()['support']['reason']] ??
                                    'Order issue',
                              ),
                              Text(
                                doc.data()['support']['comment']?.toString() ??
                                    '',
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: _busy.contains(doc.id)
                                    ? null
                                    : () => _resolve(doc),
                                child: const Text('Respond and resolve'),
                              ),
                            ],
                            if (_view == 'Awaiting rider') ...[
                              Text(
                                'Estimated dispatch: ${doc.data()['estimatedDispatchDate'] ?? 'Contact customer to confirm'}',
                              ),
                              Text(
                                'Recipient: ${doc.data()['recipientName'] ?? ''} · ${doc.data()['recipientPhone'] ?? ''}',
                              ),
                              const Text(
                                'Review rider availability and contact the customer if delayed.',
                              ),
                            ],
                            if (_view == 'Payments' &&
                                doc.data()['orderMode'] == 'manual')
                              FilledButton(
                                onPressed: _busy.contains(doc.id)
                                    ? null
                                    : () => _payment(doc.id),
                                child: const Text('Confirm payment received'),
                              ),
                            if (_view == 'Payments' &&
                                doc.data()['orderMode'] != 'manual')
                              Text(
                                'Payment method: ${paymentMethodLabel(doc.data()['orderMode'])}. Online checkouts require provider verification.',
                              ),
                            if (_view == 'Feedback')
                              Text(
                                '${doc.data()['feedback']['rating']}/5 · ${doc.data()['feedback']['comment'] ?? ''}',
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              leading: const PageBackButton(),
              centerTitle: false,
              title: const Text('Store support'),
            ),
      body: embedded ? AdminPage(child: queues) : queues,
    );
  }
}
