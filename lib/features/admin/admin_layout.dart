import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'admin_navigation_scope.dart';
import 'admin_theme.dart';

/// Shared bounds and spacing for the admin workspace, including embedded tabs.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key, required this.child});
  static const maxWidth = 1488.0;
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
        ),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class AdminHeading extends StatelessWidget {
  const AdminHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: const TextStyle(color: AdminTheme.muted)),
          ],
        ],
      );
      final buttons = Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: actions,
      );
      if (box.maxWidth < (subtitle == null ? 340 : 700) ||
          MediaQuery.textScalerOf(context).scale(1) > 1.4) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            if (actions.isNotEmpty) ...[const SizedBox(height: 16), buttons],
          ],
        );
      }
      return Row(
        crossAxisAlignment: subtitle == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Expanded(child: heading),
          if (actions.isNotEmpty) ...[const SizedBox(width: 24), buttons],
        ],
      );
    },
  );
}

class AdminBadge extends StatelessWidget {
  const AdminBadge(this.label, {super.key, this.color = AdminTheme.primary});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class AdminTable extends StatelessWidget {
  const AdminTable({
    super.key,
    required this.columns,
    required this.rows,
    this.showCheckboxColumn = true,
  });
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final bool showCheckboxColumn;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DataTable(
            headingRowColor: const WidgetStatePropertyAll(AdminTheme.panel),
            headingTextStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AdminTheme.muted,
            ),
            dataRowMinHeight: MediaQuery.textScalerOf(context).scale(1) > 1.1
                ? 112
                : 64,
            dataRowMaxHeight: MediaQuery.textScalerOf(context).scale(1) > 1.1
                ? 112
                : 64,
            horizontalMargin: 16,
            columnSpacing: 24,
            dividerThickness: 1,
            showCheckboxColumn: showCheckboxColumn,
            columns: columns,
            rows: rows,
          ),
        ),
      ),
    ),
  );
}

bool adminUsesTable(BuildContext context, double width) =>
    width >= 1000 && MediaQuery.textScalerOf(context).scale(1) <= 1.4;

class AdminEmpty extends StatelessWidget {
  const AdminEmpty(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AdminTheme.panel,
            child: Icon(icon, color: AdminTheme.primary),
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// Keeps inventory cards readable on wide admin screens and at large text sizes.
class InventoryItemList extends StatelessWidget {
  const InventoryItemList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.header,
    this.topPadding = 14,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? header;
  final double topPadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final embedded = AdminSectionScope.contains(context);
      final twoColumns = embedded && adminUsesTable(context, box.maxWidth);
      final columns = twoColumns ? 2 : 1;
      final headerCount = header == null ? 0 : 1;
      return ListView.builder(
        padding: EdgeInsets.fromLTRB(16, topPadding, 16, embedded ? 96 : 160),
        itemCount: (itemCount + columns - 1) ~/ columns + headerCount,
        itemBuilder: (context, index) {
          if (index < headerCount) return header!;
          final item = (index - headerCount) * columns;
          if (!twoColumns) return itemBuilder(context, item);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: itemBuilder(context, item)),
              const SizedBox(width: 12),
              Expanded(
                child: item + 1 < itemCount
                    ? itemBuilder(context, item + 1)
                    : const SizedBox.shrink(),
              ),
            ],
          );
        },
      );
    },
  );
}

class AdminIdentifier extends StatelessWidget {
  const AdminIdentifier(this.id, {super.key, this.orderNumber});
  final String id;
  final String? orderNumber;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Tooltip(
          message: orderNumber ?? id,
          child: Text(
            orderNumber ??
                (id.length > 12 ? '#${id.substring(0, 8)}…' : '#$id'),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      IconButton(
        tooltip: orderNumber == null
            ? 'Copy full order ID'
            : 'Copy order number',
        icon: const Icon(Icons.copy_outlined, size: 18),
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: orderNumber ?? id));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  orderNumber == null
                      ? 'Order ID copied.'
                      : 'Order number copied.',
                ),
              ),
            );
          }
        },
      ),
    ],
  );
}

class AdminMetric {
  const AdminMetric(
    this.title,
    this.value,
    this.onTap, {
    required this.icon,
    this.color = AdminTheme.primary,
  });
  final String title, value;
  final VoidCallback onTap;
  final IconData icon;
  final Color color;
}

class AdminMetricGrid extends StatelessWidget {
  const AdminMetricGrid({
    super.key,
    required this.metrics,
    this.maxColumns = 3,
  });
  final List<AdminMetric> metrics;
  final int maxColumns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 1120
          ? maxColumns
          : box.maxWidth >= 680
          ? math.min(3, maxColumns)
          : box.maxWidth >= 330
          ? math.min(2, maxColumns)
          : 1;
      final width = (box.maxWidth - 16 * (columns - 1)) / columns;
      final compact = box.maxWidth < 480 && columns == 2;
      final inset = compact ? 14.0 : 18.0;
      final iconSize = compact ? 32.0 : 36.0;
      final textTheme = Theme.of(context).textTheme;
      final titleStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
        fontWeight: FontWeight.w800,
        color: AdminTheme.muted,
      );
      final valueStyle =
          (compact ? textTheme.titleLarge! : textTheme.headlineSmall!).copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          );
      double titleHeight = 0, valueHeight = 0;
      for (final metric in metrics) {
        final title = TextPainter(
          text: TextSpan(text: metric.title, style: titleStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: math.max(1, width - 2 * inset));
        final value = TextPainter(
          text: TextSpan(text: metric.value, style: valueStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: math.max(1, width - 2 * inset));
        titleHeight = math.max(titleHeight, title.height);
        valueHeight = math.max(valueHeight, value.height);
        title.dispose();
        value.dispose();
      }
      final height = titleHeight + valueHeight + 2 * inset + iconSize + 16;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final (index, metric) in metrics.indexed)
            SizedBox(
              width: compact && index.isEven && index == metrics.length - 1
                  ? box.maxWidth
                  : width,
              height: height,
              child: Card(
                key: ValueKey('metric-${metric.title}'),
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: metric.onTap,
                  child: Padding(
                    padding: EdgeInsets.all(inset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: iconSize,
                              height: iconSize,
                              decoration: BoxDecoration(
                                color: metric.color.withValues(alpha: .09),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                metric.icon,
                                size: 18,
                                color: metric.color,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: AdminTheme.muted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(metric.value, style: valueStyle),
                        const SizedBox(height: 4),
                        Text(metric.title, style: titleStyle),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
