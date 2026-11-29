import 'package:bloom_and_bunch_kl/core/widgets/page_navigation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'florist_bouquets_tab.dart';
import 'florist_inventory_screen.dart';
import 'commerce_catalogue_screen.dart';
import '../../admin/admin_navigation_scope.dart';
import '../../admin/admin_layout.dart';

class FloristProductsScreen extends StatefulWidget {
  const FloristProductsScreen({
    super.key,
    this.initialTab = 0,
    this.initialFlowerId,
  });
  final int initialTab;
  final String? initialFlowerId;
  @override
  State<FloristProductsScreen> createState() => FloristProductsScreenState();
}

class FloristProductsScreenState extends State<FloristProductsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(
    length: 4,
    initialIndex: widget.initialTab,
    vsync: this,
  )..addListener(_changed);
  late final Set<int> _visited = {widget.initialTab};
  void _changed() {
    if (!_visited.contains(_controller.index)) {
      setState(() => _visited.add(_controller.index));
    }
  }

  void selectTab(int index) {
    setState(() => _visited.add(index));
    _controller.animateTo(index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final embedded = AdminSectionScope.contains(context);
    final tabs = TabBar(
      isScrollable: true,
      tabAlignment: embedded ? TabAlignment.start : null,
      controller: _controller,
      labelColor: embedded ? null : Colors.white,
      unselectedLabelColor: embedded ? null : Colors.white70,
      tabs: const [
        Tab(icon: Icon(Icons.local_florist), text: 'Bouquets'),
        Tab(icon: Icon(Icons.grass), text: 'Flowers'),
        Tab(icon: Icon(Icons.redeem), text: 'Add-ons'),
        Tab(icon: Icon(Icons.mail_outline), text: 'Cards'),
      ],
    );
    final inventory = TabBarView(
      controller: _controller,
      children: [
        _visited.contains(0)
            ? const FloristBouquetsTab()
            : const SizedBox.shrink(),
        _visited.contains(1)
            ? FloristInventoryScreen(
                showAppBar: false,
                flowerId: widget.initialFlowerId,
              )
            : const SizedBox.shrink(),
        _visited.contains(2)
            ? const CommerceCatalogueScreen(kind: 'addons')
            : const SizedBox.shrink(),
        _visited.contains(3)
            ? const CommerceCatalogueScreen(kind: 'card_designs')
            : const SizedBox.shrink(),
      ],
    );
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              leading: const PageBackButton(),
              centerTitle: false,
              title: const Text('Products'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              bottom: tabs,
            ),
      body: embedded
          ? AdminPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AdminHeading(title: 'Inventory'),
                  const SizedBox(height: 8),
                  tabs,
                  Expanded(child: inventory),
                ],
              ),
            )
          : inventory,
    );
  }
}
