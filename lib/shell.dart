import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens_auth.dart';
import 'screens_main.dart';
import 'screens_manage.dart';
import 'theme.dart';

/// Bottom navigation: Dashboard / Orders / Products / Quotes / Services /
/// Profile.
/// Tablet par NavigationRail (responsive). Earnings dashboard/profile se
/// khulta hai.
class MainShell extends StatefulWidget {
  final SupplierState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  void _openEarnings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EarningsScreen(state: widget.state),
      ),
    );
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(state: widget.state),
      ),
      (Route<dynamic> r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SupplierState state = widget.state;
    final List<Widget> pages = <Widget>[
      DashboardScreen(
        state: state,
        onOpenOrders: () => _go(1),
        onOpenProducts: () => _go(2),
        onOpenQuotes: () => _go(3),
        onOpenServices: () => _go(4),
        onOpenEarnings: _openEarnings,
      ),
      OrdersScreen(state: state),
      ProductsScreen(state: state),
      QuotesScreen(state: state),
      ServicesScreen(state: state),
      ShopProfileScreen(
        state: state,
        onOpenEarnings: _openEarnings,
        onOpenServices: () => _go(4),
        onLogout: _logout,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool tablet = constraints.maxWidth >= 900;
        final Widget body = IndexedStack(index: _index, children: pages);

        if (tablet) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                AnimatedBuilder(
                  animation: state,
                  builder: (BuildContext context, Widget? _) {
                    return NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: _go,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: Colors.white,
                      selectedIconTheme:
                          const IconThemeData(color: AppColors.orange),
                      selectedLabelTextStyle: const TextStyle(
                        color: AppColors.orange,
                        fontWeight: FontWeight.w800,
                      ),
                      destinations: <NavigationRailDestination>[
                        const NavigationRailDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard),
                          label: Text('Dashboard'),
                        ),
                        NavigationRailDestination(
                          icon: Badge(
                            isLabelVisible: state.newOrdersCount > 0,
                            label: Text('${state.newOrdersCount}'),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          selectedIcon: Badge(
                            isLabelVisible: state.newOrdersCount > 0,
                            label: Text('${state.newOrdersCount}'),
                            child: const Icon(Icons.receipt_long),
                          ),
                          label: const Text('Orders'),
                        ),
                        const NavigationRailDestination(
                          icon: Icon(Icons.inventory_2_outlined),
                          selectedIcon: Icon(Icons.inventory_2),
                          label: Text('Products'),
                        ),
                        NavigationRailDestination(
                          icon: Badge(
                            isLabelVisible: state.pendingQuotesCount > 0,
                            label: Text('${state.pendingQuotesCount}'),
                            child: const Icon(Icons.request_quote_outlined),
                          ),
                          selectedIcon: Badge(
                            isLabelVisible: state.pendingQuotesCount > 0,
                            label: Text('${state.pendingQuotesCount}'),
                            child: const Icon(Icons.request_quote),
                          ),
                          label: const Text('Quotes'),
                        ),
                        NavigationRailDestination(
                          icon: Badge(
                            isLabelVisible: state.pendingServicesCount > 0,
                            label: Text('${state.pendingServicesCount}'),
                            child: const Icon(Icons.handyman_outlined),
                          ),
                          selectedIcon: Badge(
                            isLabelVisible: state.pendingServicesCount > 0,
                            label: Text('${state.pendingServicesCount}'),
                            child: const Icon(Icons.handyman),
                          ),
                          label: const Text('Services'),
                        ),
                        const NavigationRailDestination(
                          icon: Icon(Icons.storefront_outlined),
                          selectedIcon: Icon(Icons.storefront),
                          label: Text('Profile'),
                        ),
                      ],
                    );
                  },
                ),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          body: body,
          bottomNavigationBar: AnimatedBuilder(
            animation: state,
            builder: (BuildContext context, Widget? _) {
              return NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _go,
                backgroundColor: Colors.white,
                indicatorColor: AppColors.lightBlue,
                destinations: <NavigationDestination>[
                  const NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon:
                        Icon(Icons.dashboard, color: AppColors.orange),
                    label: 'Dashboard',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: state.newOrdersCount > 0,
                      label: Text('${state.newOrdersCount}'),
                      child: const Icon(Icons.receipt_long_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: state.newOrdersCount > 0,
                      label: Text('${state.newOrdersCount}'),
                      child: const Icon(Icons.receipt_long,
                          color: AppColors.orange),
                    ),
                    label: 'Orders',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.inventory_2_outlined),
                    selectedIcon:
                        Icon(Icons.inventory_2, color: AppColors.orange),
                    label: 'Products',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: state.pendingQuotesCount > 0,
                      label: Text('${state.pendingQuotesCount}'),
                      child: const Icon(Icons.request_quote_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: state.pendingQuotesCount > 0,
                      label: Text('${state.pendingQuotesCount}'),
                      child: const Icon(Icons.request_quote,
                          color: AppColors.orange),
                    ),
                    label: 'Quotes',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: state.pendingServicesCount > 0,
                      label: Text('${state.pendingServicesCount}'),
                      child: const Icon(Icons.handyman_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: state.pendingServicesCount > 0,
                      label: Text('${state.pendingServicesCount}'),
                      child:
                          const Icon(Icons.handyman, color: AppColors.orange),
                    ),
                    label: 'Services',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.storefront_outlined),
                    selectedIcon:
                        Icon(Icons.storefront, color: AppColors.orange),
                    label: 'Profile',
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
