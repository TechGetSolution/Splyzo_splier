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
  final VoidCallback onOpenEarnings;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onOpenOrders,
    required this.onOpenProducts,
    required this.onOpenQuotes,
    required this.onOpenEarnings,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        final List<SupplierOrder> recent = state.orders.take(3).toList();
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: <Widget>[
                const Icon(Icons.apartment, color: AppColors.orange),
                const SizedBox(width: 4),
                const Text('Splyzo Supplier'),
                const Spacer(),
                StatusChip(
                  label: state.shopOpen ? 'Open' : 'Closed',
                  background: state.shopOpen
                      ? const Color(0xFFE2F5E9)
                      : const Color(0xFFFBE7E7),
                  foreground:
                      state.shopOpen ? AppColors.green : Colors.red,
                ),
              ],
            ),
          ),
          body: ResponsiveBody(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: <Widget>[
                const SizedBox(height: 16),
                Text(
                  'Namaste, ${state.ownerName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.shopName} • ${state.area} • ★ ${state.rating}',
                  style: const TextStyle(color: AppColors.textGrey),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints c) {
                    final int cols = c.maxWidth >= 900
                        ? 4
                        : c.maxWidth >= 560
                            ? 4
                            : 2;
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.25,
                      children: <Widget>[
                        _statCard(
                          icon: Icons.fiber_new_outlined,
                          label: 'New orders',
                          value: '${state.newOrdersCount}',
                          onTap: onOpenOrders,
                        ),
                        _statCard(
                          icon: Icons.local_shipping_outlined,
                          label: 'Active orders',
                          value: '${state.activeOrdersCount}',
                          onTap: onOpenOrders,
                        ),
                        _statCard(
                          icon: Icons.request_quote_outlined,
                          label: 'Pending quotes',
                          value: '${state.pendingQuotesCount}',
                          onTap: onOpenQuotes,
                        ),
                        _statCard(
                          icon: Icons.inventory_2_outlined,
                          label: 'Products in stock',
                          value:
                              '${state.inStockCount}/${state.products.length}',
                          onTap: onOpenProducts,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: onOpenEarnings,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[
                          AppColors.navyDark,
                          Color(0xFF14509E),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Total Earnings (delivered)',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                money(state.deliveredEarnings),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pipeline mein: ${money(state.pipelineValue)} ke active orders',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.payments_outlined,
                            color: AppColors.orange, size: 42),
                      ],
                    ),
                  ),
                ),
                SectionTitle(
                  title: 'Recent orders',
                  actionLabel: 'See All →',
                  onAction: onOpenOrders,
                ),
                if (recent.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Abhi koi order nahi hai',
                    subtitle: 'Naya order aate hi yahan dikhega.',
                  )
                else
                  ...recent.map((SupplierOrder order) {
                    return InkWell(
                      onTap: onOpenOrders,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: WhiteCard(
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppColors.lightBlue,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                    Icons.receipt_long_outlined,
                                    color: AppColors.navy),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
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
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  Text(
                                    money(order.total),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusChip.forOrderStatus(
                                      order.status, order.statusLabel),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                const SectionTitle(title: 'Quick actions'),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints c) {
                    final int cols = c.maxWidth >= 700 ? 4 : 2;
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.7,
                      children: <Widget>[
                        _actionCard(Icons.add_box_outlined, 'Add Product',
                            onOpenProducts),
                        _actionCard(Icons.receipt_long_outlined,
                            'Orders Dekho', onOpenOrders),
                        _actionCard(Icons.request_quote_outlined,
                            'Quotes Reply', onOpenQuotes),
                        _actionCard(Icons.payments_outlined, 'Earnings',
                            onOpenEarnings),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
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
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textGrey),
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
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppColors.navy, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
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
                    gradient: const LinearGradient(
                      colors: <Color>[AppColors.navyDark, Color(0xFF14509E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Total Earnings (delivered orders)',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        money(state.deliveredEarnings),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.local_shipping_outlined,
                              color: AppColors.orange, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'Active pipeline: ${money(state.pipelineValue)}',
                            style: const TextStyle(color: Colors.white),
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
                      child: WhiteCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text('Delivered orders',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textGrey)),
                            const SizedBox(height: 6),
                            Text(
                              '${delivered.length}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: WhiteCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text('Average order value',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textGrey)),
                            const SizedBox(height: 6),
                            Text(
                              delivered.isEmpty
                                  ? money(0)
                                  : money(state.deliveredEarnings /
                                      delivered.length),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SectionTitle(title: 'Delivered orders se kamai'),
                if (delivered.isEmpty)
                  const EmptyState(
                    icon: Icons.payments_outlined,
                    title: 'Abhi koi delivered order nahi hai',
                    subtitle:
                        'Order deliver hote hi kamai yahan dikhegi.',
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
                            Text(
                              '+ ${money(order.total)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.green,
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
}
