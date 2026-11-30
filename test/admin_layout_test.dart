// ignore_for_file: subtype_of_sealed_class
import 'package:bloom_and_bunch_kl/features/admin/admin_dashboard_screen.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_layout.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_navigation_scope.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_order_detail_screen.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_orders_screen.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_riders_screen.dart';
import 'package:bloom_and_bunch_kl/features/admin/admin_staff_screen.dart';
import 'package:bloom_and_bunch_kl/features/admin/rider_history_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Metadata extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => false;
}

class _OrderSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _OrderSnapshot(this.order);
  final Map<String, dynamic> order;

  @override
  Map<String, dynamic> data() => order;
}

class _Snapshot extends Fake implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [];
  @override
  SnapshotMetadata get metadata => _Metadata();
}

class _Query extends Fake implements Query<Map<String, dynamic>> {
  @override
  Query<Map<String, dynamic>> limit(int value) => this;
  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => Stream.value(_Snapshot());
}

const _people = [
  {
    'uid': 'admin',
    'name': 'Protected administrator',
    'email': 'admin@example.test',
    'phone': '',
    'roles': ['admin'],
    'suspended': false,
  },
  {
    'uid': 'rider',
    'name': 'A rider with a very long display name',
    'email': 'long.staff.address@example.test',
    'phone': '',
    'roles': ['customer', 'rider'],
    'suspended': false,
  },
];
const _riders = [
  {'uid': 'idle', 'name': 'Idle rider', 'suspended': false},
  {
    'uid': 'working',
    'name': 'Delivering rider',
    'suspended': false,
    'activeDeliveryId': 'order-working',
  },
];
const _records = [
  {
    'id': 'long-order-reference-for-copy',
    'riderName': 'A rider with a long display name',
    'orderStatus': 'Awaiting Customer Confirmation',
  },
];

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app(Widget child, {double scale = 1}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void main() {
  for (final (width, scale) in [(390.0, 2.0), (1440.0, 1.0)]) {
    testWidgets(
      'order details use the correct provider and contextual dialogs at $width',
      (tester) async {
        _size(tester, Size(width, 1000));
        final order = _OrderSnapshot({
          'orderNumber': '#ORDER0011',
          'orderStatus': 'Completed',
          'paymentStatus': 'paid',
          'orderMode': 'stripe_sandbox',
          'totalAmount': 28,
          'paymentId': 'sample-provider-reference',
          'createdAt': Timestamp.fromMillisecondsSinceEpoch(0),
          'support': {
            'status': 'open',
            'reason': 'wrong_address',
            'comment': 'Please check the gate.',
          },
        });
        await tester.pumpWidget(
          _app(
            AdminOrderDetailScreen(
              orderId: 'test-order',
              orderStream: Stream.value(order),
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Order #ORDER0011'), findsOneWidget);
        expect(find.textContaining('ToyyibPay'), findsNothing);
        final verify = find.text('Verify payment').hitTestable();
        await tester.scrollUntilVisible(
          verify,
          220,
          maxScrolls: 25,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Stripe checkout'), findsOneWidget);
        expect(find.text('sample-provider-reference'), findsNothing);
        await tester.tap(verify);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Check the payment status for Order #ORDER0011 using Stripe checkout.',
          ),
          findsOneWidget,
        );
        if (scale == 1) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.tap(find.text('Cancel'));
        }
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);

        final respond = find.text('Respond and resolve').hitTestable();
        await tester.scrollUntilVisible(
          respond,
          220,
          maxScrolls: 25,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(respond);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Order #ORDER0011'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Address or entrance problem'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Send response and resolve'));
        await tester.pumpAndSettle();
        expect(
          find.text('Describe how the issue was resolved.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'overview shows payments, every tracking stage and recent order links',
    (tester) async {
      _size(tester, const Size(1920, 1200));
      Widget? opened;
      var summaryLoads = 0;
      await tester.pumpWidget(
        _app(
          AdminNavigationScope(
            open: (page) => opened = page,
            child: AdminOverview(
              summaryLoader: () async {
                summaryLoads++;
                return {
                  'generatedAt': 0,
                  'completed': 14,
                  'recentOrders': [
                    {
                      'id': 'legacy-order',
                      'orderNumber': '#ORDER0050',
                      'recipientName': 'Rina',
                      'orderStatus': 'Delivered',
                    },
                    {
                      'id': 'expired-order',
                      'orderStatus': 'Cancelled',
                      'paymentStatus': 'expired',
                    },
                    {'id': 'cancelled-order', 'orderStatus': 'Cancelled'},
                  ],
                };
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cards = find.descendant(
        of: find.byType(AdminMetricGrid),
        matching: find.byType(Card),
      );
      expect(cards, findsNWidgets(12));
      final sizes = List.generate(12, (i) => tester.getSize(cards.at(i)));
      expect(sizes.take(3).every((size) => size == sizes.first), isTrue);
      expect(sizes.skip(3).take(6).every((size) => size == sizes[3]), isTrue);
      final tops = List.generate(12, (i) => tester.getTopLeft(cards.at(i)).dy);
      expect(tops.take(3).toSet().length, 1);
      expect(tops.skip(3).take(6).toSet().length, 1);
      expect(tops.skip(9).toSet().length, 1);
      expect(tops[3], greaterThan(tops[0]));
      expect(tops[9], greaterThan(tops[3]));
      expect(find.textContaining('Manual payments'), findsNothing);
      expect(find.text('Payments this month'), findsOneWidget);
      expect(find.text('Completed checkout value this month'), findsOneWidget);
      expect(find.textContaining('Payment totals use'), findsNothing);
      expect(find.textContaining('Updated '), findsNothing);
      expect(find.textContaining('Refreshes every 30 seconds'), findsNothing);
      expect(find.text('Delivered'), findsOneWidget);
      expect(find.text('Payment expired'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);

      await tester.tap(find.text('Completed'));
      expect((opened as AdminOrdersScreen).initialStatus, 'Completed');
      await tester.tap(find.text('Rider assigned'));
      expect((opened as AdminOrdersScreen).initialStatus, 'Rider assigned');
      await tester.tap(find.text('Payment pending'));
      expect((opened as AdminOrdersScreen).initialPayment, 'pending');
      await tester.tap(find.text('Payments this month'));
      final liveOrders = opened as AdminOrdersScreen;
      expect(liveOrders.initialMode, 'stripe_live');
      expect(liveOrders.initialPayment, 'paid');
      expect(liveOrders.initialDateField, 'paidAt');
      await tester.tap(find.text('Completed checkout value this month'));
      final demoOrders = opened as AdminOrdersScreen;
      expect(demoOrders.initialMode, 'sandbox');
      expect(demoOrders.initialPayment, 'paid');
      expect(demoOrders.initialDateField, 'paidAt');
      await tester.tap(find.text('#ORDER0050'));
      expect((opened as AdminOrderDetailScreen).orderId, 'legacy-order');

      expect(summaryLoads, 1);
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();
      expect(summaryLoads, 2);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(summaryLoads, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('orders show a clear detail action and compact filters', (
    tester,
  ) async {
    _size(tester, const Size(1440, 960));
    Widget? opened;
    await tester.pumpWidget(
      _app(
        AdminNavigationScope(
          open: (page) => opened = page,
          child: AdminSectionScope(
            child: AdminOrdersScreen(
              initialPayment: 'paid',
              initialDateField: 'paidAt',
              ordersLoader: (_) async => {
                'orders': [
                  {
                    'id': 'order-one',
                    'orderNumber': '#ORDER0001',
                    'recipientName': 'Rina',
                    'orderStatus': 'Rider assigned',
                    'paymentStatus': 'paid',
                    'orderMode': 'stripe_sandbox',
                    'totalAmount': 60,
                  },
                ],
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNothing);
    expect(find.text('Checkout complete\nStripe checkout'), findsOneWidget);
    expect(find.text('Payment date range'), findsOneWidget);
    await tester.tap(find.text('View'));
    expect((opened as AdminOrderDetailScreen).orderId, 'order-one');

    tester.view.physicalSize = const Size(390, 960);
    await tester.pumpAndSettle();
    expect(find.textContaining('#ORDER0001'), findsOneWidget);
    expect(find.text('Payment date range'), findsNothing);
    await tester.tap(find.text('Filters applied'));
    await tester.pumpAndSettle();
    expect(find.text('Payment date range'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'admin inventory adapts its columns without dropping the last item',
    (tester) async {
      _size(tester, const Size(1440, 960));
      await tester.pumpWidget(
        _app(
          AdminSectionScope(
            child: InventoryItemList(
              itemCount: 3,
              header: const Text('Inventory header'),
              itemBuilder: (_, index) =>
                  SizedBox(height: 64, child: Text('Item $index')),
            ),
          ),
        ),
      );
      final first = find.text('Item 0');
      final second = find.text('Item 1');
      final third = find.text('Item 2');
      expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
      expect(
        tester.getTopLeft(third).dy,
        greaterThan(tester.getTopLeft(first).dy),
      );

      tester.view.physicalSize = const Size(390, 960);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(second).dx, tester.getTopLeft(first).dx);
      expect(
        tester.getTopLeft(second).dy,
        greaterThan(tester.getTopLeft(first).dy),
      );
      expect(third, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rider directory offers contact review for every rider and loads more riders automatically',
    (tester) async {
      _size(tester, const Size(1440, 1000));
      final requests = <String?>[];
      await tester.pumpWidget(
        _app(
          AdminRiderDirectory(
            ridersLoader: (after) async {
              requests.add(after);
              return {
                'riders': after == null
                    ? _riders.take(1).toList()
                    : _riders.skip(1).toList(),
                'next': after == null ? 'next-rider' : null,
              };
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.byType(PopupMenuButton<String>), findsNWidgets(2));
      expect(find.textContaining('No recent shared locations'), findsOneWidget);
      expect(requests, [null, 'next-rider']);
      expect(find.text('Next'), findsNothing);
      expect(find.text('Previous'), findsNothing);
      final beforeReload = requests.length;
      await tester.tap(find.byTooltip('Reload'));
      await tester.pumpAndSettle();
      expect(requests[beforeReload], isNull);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'staff desktop separates roles, access and missing phone values',
    (tester) async {
      _size(tester, const Size(1440, 1000));
      await tester.pumpWidget(
        _app(AdminStaffScreen(peopleLoader: (_) async => {'people': _people})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(
        find.byTooltip('Administrator access is protected'),
        findsOneWidget,
      );
      expect(find.text('Roles'), findsOneWidget);
      expect(find.text('Access'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('desktop history abbreviates IDs and opens the selected order', (
    tester,
  ) async {
    _size(tester, const Size(1440, 1000));
    String? opened;
    await tester.pumpWidget(
      _app(
        AdminPage(
          child: ListView(
            children: [
              AdminDeliveryRecords(
                records: _records,
                onOpen: (id) => opened = id,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('#long-ord…'), findsOneWidget);
    expect(find.byTooltip('Copy full order ID'), findsOneWidget);
    await tester.tap(find.text('View'));
    expect(opened, _records.first['id']);
    expect(find.text('Not recorded'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('embedded history has one heading and no nested app bar', (
    tester,
  ) async {
    _size(tester, const Size(1440, 1000));
    await tester.pumpWidget(
      _app(
        RiderHistoryScreen(
          embedded: true,
          queryOverride: _Query(),
          ridersLoader: (_) async => {'riders': [], 'next': null},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Delivery history'), findsOneWidget);
    expect(find.text('No deliveries match these filters.'), findsOneWidget);
    expect(find.byTooltip('Reload'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final width in [320.0, 768.0]) {
    testWidgets(
      'admin layouts fit width $width with double text and reachable pagination',
      (tester) async {
        _size(tester, Size(width, 800));
        final screens = [
          AdminOverview(summaryLoader: () async => {'generatedAt': 0}),
          AdminRiderDirectory(ridersLoader: (_) async => {'riders': _riders}),
          AdminStaffScreen(peopleLoader: (_) async => {'people': _people}),
          RiderHistoryScreen(
            embedded: true,
            queryOverride: _Query(),
            ridersLoader: (_) async => {'riders': [], 'next': null},
          ),
          AdminPage(
            child: ListView(
              children: [
                AdminDeliveryRecords(records: _records, onOpen: (_) {}),
              ],
            ),
          ),
        ];
        for (final screen in screens) {
          await tester.pumpWidget(_app(screen, scale: 2));
          await tester.pumpAndSettle();
          expect(find.byType(DataTable), findsNothing);
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType}',
          );
          if (screen is AdminRiderDirectory ||
              screen is AdminStaffScreen ||
              screen is RiderHistoryScreen) {
            await tester.scrollUntilVisible(
              find.byTooltip('Reload'),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }
}
