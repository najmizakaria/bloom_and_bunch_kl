import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/constants/fulfillment_constants.dart';
import '../../core/services/admin_service.dart';
import '../../core/utils/malaysia_time.dart';
import '../../core/widgets/firestore_page.dart';
import 'admin_widgets.dart';
import 'admin_order_detail_screen.dart';
import 'admin_layout.dart';
import 'admin_navigation_scope.dart';
import 'admin_theme.dart';

class AdminActivityScreen extends StatefulWidget {
  const AdminActivityScreen({super.key, this.audit = false});
  final bool audit;

  @override
  State<AdminActivityScreen> createState() => _AdminActivityScreenState();
}

class _AdminActivityScreenState extends State<AdminActivityScreen> {
  final _references = <String, Future<Map<String, dynamic>>>{};

  String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  String? _orderId(Map<String, dynamic> entry) =>
      _text(entry['orderId']) ??
      switch (entry['action']) {
        'order_updated' || 'payment_verified' => _text(entry['target']),
        _ => null,
      };

  bool _isSystem(String? actorId) =>
      actorId == null || actorId.toLowerCase() == 'system';

  @override
  void didUpdateWidget(covariant AdminActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audit != widget.audit) _references.clear();
  }

  void _loadReferences(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final missing = <String>[];
    for (final doc in docs) {
      final entry = doc.data();
      final needsNumber =
          _orderId(entry) != null && _text(entry['orderNumber']) == null;
      final needsName = widget.audit && !_isSystem(_text(entry['actorId']));
      if ((needsNumber || needsName) && !_references.containsKey(doc.id)) {
        missing.add(doc.id);
      }
    }
    for (var start = 0; start < missing.length; start += 20) {
      final ids = missing.skip(start).take(20).toList();
      late final Future<Map<String, dynamic>> batch;
      batch = AdminService()
          .call('adminActivityReferences', {
            'feed': widget.audit ? 'history' : 'alerts',
            'ids': ids,
          })
          .onError((_, _) {
            for (final id in ids) {
              if (identical(_references[id], batch)) _references.remove(id);
            }
            return <String, dynamic>{'_lookupFailed': true};
          });
      for (final id in ids) {
        _references[id] = batch;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final audit = widget.audit;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Please sign in.')));
    }
    Widget records(Map<String, dynamic> prefs) => FirestorePage(
      query: FirebaseFirestore.instance
          .collection(audit ? 'admin_audit' : 'admin_alerts')
          .orderBy('createdAt', descending: true),
      emptyMessage: audit
          ? 'No recorded administrative actions.'
          : 'No admin alerts yet.',
      builder: (context, docs) {
        final visible = docs
            .where((d) => audit || prefs[d.data()['kind']] != false)
            .toList();
        if (visible.isEmpty) {
          return AdminEmpty(
            audit
                ? 'No recorded administrative actions.'
                : 'No alerts match your saved preferences.',
            icon: audit ? Icons.history : Icons.notifications_outlined,
          );
        }
        _loadReferences(visible);
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 72),
          itemCount: visible.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, indent: 16, endIndent: 16),
          itemBuilder: (context, index) {
            final doc = visible[index];
            final entry = doc.data();
            final orderId = _orderId(entry);
            final actorId = _text(entry['actorId']);
            final action = (entry['action'] ?? 'Activity')
                .toString()
                .replaceAll('_', ' ')
                .trim();
            final title =
                entry['title']?.toString() ??
                (action.isEmpty
                    ? 'Activity'
                    : '${action[0].toUpperCase()}${action.substring(1)}');
            final createdAt = entry['createdAt'];
            final date = createdAt is Timestamp
                ? malaysiaTime(createdAt.toDate())
                : 'Time not recorded';
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: AdminTheme.panel,
                foregroundColor: AdminTheme.primary,
                child: Icon(
                  audit ? Icons.history : Icons.notifications_outlined,
                  size: 20,
                ),
              ),
              title: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              subtitle: FutureBuilder<Map<String, dynamic>>(
                key: ValueKey(doc.id),
                future: _references[doc.id],
                builder: (context, snapshot) {
                  final result = snapshot.data?[doc.id];
                  final resolved = result is Map ? result : null;
                  final lookupFailed = snapshot.data?['_lookupFailed'] == true;
                  final waiting =
                      snapshot.connectionState == ConnectionState.waiting;
                  final orderNumber =
                      _text(entry['orderNumber']) ??
                      _text(resolved?['orderNumber']);
                  final reference = orderId == null
                      ? orderNumber ?? entry['target']?.toString()
                      : orderNumber ??
                            (waiting
                                ? null
                                : lookupFailed
                                ? 'Couldn’t load order number'
                                : 'Order number unavailable');
                  final actor = _isSystem(actorId)
                      ? 'System'
                      : _text(resolved?['actorName']) ??
                            (waiting
                                ? null
                                : lookupFailed
                                ? 'Couldn’t load name'
                                : 'Name unavailable');
                  final status = _text(entry['status']);
                  return Text(
                    [
                      ?reference,
                      if (orderId != null && status != null)
                        status == OrderStatuses.completed
                            ? 'Completed'
                            : OrderStatuses.label(status),
                      if (actor == null) date else '$actor · $date',
                    ].join('\n'),
                  );
                },
              ),
              trailing: orderId == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: orderId != null
                  ? () => openAdminPage(
                      context,
                      AdminOrderDetailScreen(orderId: orderId),
                    )
                  : null,
            );
          },
        );
      },
    );
    final embedded = AdminSectionScope.contains(context);
    final content = audit
        ? records({})
        : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .doc('admin_preferences/$uid')
                .snapshots(),
            builder: (context, s) {
              if (s.hasError) {
                return const Center(
                  child: Text(
                    'Could not load notification preferences. Reopen to retry.',
                  ),
                );
              }
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return records(s.data?.data() ?? {});
            },
          );
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              title: Text(audit ? 'Administrative activity' : 'Admin alerts'),
            ),
      body: embedded
          ? AdminPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminHeading(
                    title: audit ? 'Activity history' : 'Admin alerts',
                    subtitle: audit
                        ? 'Recorded staff, order, payment and store changes.'
                        : 'Order, stock, support and rider notifications.',
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Card(clipBehavior: Clip.antiAlias, child: content),
                  ),
                ],
              ),
            )
          : content,
    );
  }
}
