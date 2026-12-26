import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  final SupplierState state;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenProducts;
  final VoidCallback onOpenQuotes;
  final VoidCallback onOpenServices;
  final VoidCallback onOpenEarnings;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onOpenOrders,
    required this.onOpenProducts,
    required this.onOpenQuotes,
    required this.onOpenServices,
    required this.onOpenEarnings,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        final List<SupplierOrder> nearby = state.nearbyOrders.take(4).toList();
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: <Widget>[
                const Icon(Icons.apartment, color: AppColors.orange),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Splyzo Supplier',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(
                  label: state.shopOpen ? 'Open' : 'Closed',
                  background: state.shopOpen
                      ? const Color(0xFFE2F5E9)
                      : const Color(0xFFFBE7E7),
                  foreground: state.shopOpen ? AppColors.green : Colors.red,
                ),
              ],
            ),
          ),
          body: ResponsiveBody(
            child: RefreshIndicator(
              onRefresh: state.loadRemote,
              color: AppColors.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: <Widget>[
                  const SizedBox(height: 16),
                  Text(
                    'Namaste, ${state.ownerName}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.shopName} • ${state.area} • ★ ${state.rating}'
                    '${state.usingDemoData ? ' • Demo data' : ''}',
                    style: const TextStyle(color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 16),
                  _storeToggleCard(context),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints c) {
                      final int cols = c.maxWidth >= 560 ? 4 : 2;
                      final double scale =
                          MediaQuery.textScalerOf(context).scale(1);
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: cols,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 128 * scale.clamp(1.0, 1.6),
                        children: <Widget>[
                          _statCard(
                            icon: Icons.today_outlined,
                            label: 'Aaj ke orders',
                            value: '${state.todayOrdersCount}',
                            onTap: onOpenOrders,
                          ),
                          _statCard(
                            icon: Icons.fiber_new_outlined,
                            label: 'New orders',
                            value: '${state.newOrdersCount}',
                            onTap: onOpenOrders,
                          ),
                          _statCard(
                            icon: Icons.request_quote_outlined,
                            label: 'Pending quotes',
                            value: '${state.pendingQuotesCount}',
                            onTap: onOpenQuotes,
                          ),
                          _statCard(
                            icon: Icons.warning_amber_outlined,
                            label: 'Low stock items',
                            value: '${state.lowStockCount}',
                            onTap: onOpenProducts,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _earningsCard(),
                  if (state.lowStockProducts.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    _lowStockAlert(),
                  ],
                  SectionTitle(
                    title: 'Paas ke customer orders',
                    actionLabel: 'See All →',
                    onAction: onOpenOrders,
                  ),
                  if (nearby.isEmpty)
                    const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Abhi koi active order nahi hai',
                      subtitle: 'Naya order aate hi yahan dikhega.',
                    )
                  else
                    ...nearby.map(
                        (SupplierOrder order) => _nearbyCard(context, order)),
                  const SectionTitle(title: 'Quick actions'),
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints c) {
                      final int cols = c.maxWidth >= 700 ? 5 : 3;
                      final double scale =
                          MediaQuery.textScalerOf(context).scale(1);
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: cols,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 92 * scale.clamp(1.0, 1.6),
                        children: <Widget>[
                          _actionCard(Icons.add_box_outlined, 'Add Product',
                              onOpenProducts),
                          _actionCard(Icons.receipt_long_outlined,
                              'Orders Dekho', onOpenOrders),
                          _actionCard(Icons.request_quote_outlined,
                              'Quotes Reply', onOpenQuotes),
                          _actionCard(Icons.handyman_outlined,
                              'Expert Services', onOpenServices),
                          _actionCard(Icons.payments_outlined, 'Earnings',
                              onOpenEarnings),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Bada Open/Closed toggle — backend try + local demo fallback.
  Widget _storeToggleCard(BuildContext context) {
    final bool open = state.shopOpen;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: open ? const Color(0xFFE2F5E9) : const Color(0xFFFBE7E7),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: open ? AppColors.green : Colors.red, width: 1.4),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              open ? Icons.storefront : Icons.storefront_outlined,
              color: open ? AppColors.green : Colors.red,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  open ? 'Dukaan OPEN hai' : 'Dukaan CLOSED hai',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: open ? AppColors.green : Colors.red,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  open
                      ? 'Customers aapko "Open now" mein dekh rahe hain'
                      : 'Customers ko dukaan band dikh rahi hai',
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textGrey),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 1.15,
            child: Switch(
              value: open,
              activeThumbColor: AppColors.green,
              onChanged: (bool v) async {
                final bool synced = await state.setShopOpen(v);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      v
                          ? 'Dukaan open kar di gayi${synced ? '' : ' (demo)'}'
                          : 'Dukaan band kar di gayi${synced ? '' : ' (demo)'}',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _earningsCard() {
    return InkWell(
      onTap: onOpenEarnings,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.freshGradient,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Aaj ki kamai',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      money(state.todayEarnings),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Total kamai: ${money(state.totalEarnings)}'
                    ' • Pipeline: ${money(state.pipelineValue)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.payments_outlined,
                color: AppColors.orange, size: 42),
          ],
        ),
      ),
    );
  }

  Widget _lowStockAlert() {
    return InkWell(
      onTap: onOpenProducts,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6E5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.orange),
        ),
        child: Row(
          children: <Widget>[
            const Icon(Icons.warning_amber_outlined,
                color: AppColors.orange, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Low stock alert: ${state.lowStockCount} item khatam hone wale hain',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.lowStockProducts
                        .map((SupplierProduct p) =>
                            '${p.name} (${p.totalStock} ${p.unit} bacha)')
                        .join(' • '),
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.orange),
          ],
        ),
      ),
    );
  }

  Widget _nearbyCard(BuildContext context, SupplierOrder order) {
    final bool isNew = state.isNewOrder(order.id);
    return InkWell(
      onTap: onOpenOrders,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: WhiteCard(
          backgroundColor: isNew ? const Color(0xFFEAF7EC) : Colors.white,
          borderColor: isNew ? AppColors.orange : AppColors.border,
          borderWidth: isNew ? 1.4 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.receipt_long_outlined,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          order.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          '${order.customerName} • ${order.address}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textGrey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            money(order.total),
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: StatusChip.forOrderStatus(
                              order.status, order.statusLabel),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  DeliveryBadge(
                      deliveryType: order.deliveryType,
                      label: order.deliveryLabel),
                  DistanceChip(label: order.distanceLabel),
                  if (isNew) const NayaBadge(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: WhiteCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppColors.orange, size: 26),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionCard(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.mintSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppColors.primary, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Earnings ----------------

class EarningsScreen extends StatelessWidget {
  final SupplierState state;
  const EarningsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        final List<SupplierOrder> delivered = state.orders
            .where((SupplierOrder o) => o.status == 'DELIVERED')
            .toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Earnings')),
          body: ResponsiveBody(
            maxWidth: 860,
            child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 32),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppColors.freshGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Aaj ki kamai',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          money(state.todayEarnings),
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.payments_outlined,
                              color: AppColors.orange, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Total kamai: ${money(state.totalEarnings)}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.local_shipping_outlined,
                              color: AppColors.orange, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Active pipeline: ${money(state.pipelineValue)}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child:
                          _miniStat('Delivered orders', '${delivered.length}'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _miniStat(
                        'Average order value',
                        delivered.isEmpty
                            ? money(0)
                            : money(state.deliveredEarnings / delivered.length),
                      ),
                    ),
                  ],
                ),
                const SectionTitle(title: 'Delivered orders se kamai'),
                if (delivered.isEmpty)
                  const EmptyState(
                    icon: Icons.payments_outlined,
                    title: 'Abhi koi delivered order nahi hai',
                    subtitle: 'Order deliver hote hi kamai yahan dikhegi.',
                  )
                else
                  ...delivered.map((SupplierOrder order) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: WhiteCard(
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 46,
                              height: 46,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE2F5E9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check,
                                  color: AppColors.green),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    order.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    '${order.customerName} • ${order.dateLabel}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGrey),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width * 0.45),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '+ ${money(order.total)}',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.green,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 8),
                const Text(
                  'Note: Online payment settlement aur commission real payment gateway connect hone ke baad yahan dikhega. Abhi amounts delivered orders ke total par based hain.',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _miniStat(String label, String value) {
    return WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
