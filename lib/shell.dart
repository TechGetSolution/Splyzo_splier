import 'dart:async';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens_auth.dart';
import 'screens_main.dart';
import 'screens_manage.dart';
import 'theme.dart';
import 'widgets.dart';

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

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  StreamSubscription<LiveArrival>? _arrivalSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Login ke baad orders/quotes/bookings har 10 second mein khud
    // refresh (state ke andar backoff hai: backend band/demo ho to
    // dheere). Naya item aaye to snackbar banner dikhao.
    widget.state.startLiveUpdates();
    _arrivalSub = widget.state.liveArrivals.listen(_showArrivalBanner);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _arrivalSub?.cancel();
    widget.state.stopLiveUpdates();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    // Screen band / app background: polling band (battery/data).
    // Wapas khulte hi turant ek poll, phir 10 second wala silsila.
    widget.state.setLiveForeground(lifecycle == AppLifecycleState.resumed);
  }

  void _showArrivalBanner(LiveArrival arrival) {
    if (!mounted) return;
    final int tab = switch (arrival.firstKind) {
      LiveItemKind.order => 1,
      LiveItemKind.quote => 3,
      LiveItemKind.service => 4,
    };
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: <Widget>[
            const Icon(Icons.notifications_active,
                color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                arrival.message,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'Dekho',
          textColor: AppColors.accentSoft,
          onPressed: () => _go(tab),
        ),
      ),
    );
  }

  void _go(int i) => setState(() => _index = i);

  void _openEarnings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EarningsScreen(state: widget.state),
      ),
    );
  }

  void _logout() {
    widget.state.logout();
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
        final Widget stack = IndexedStack(index: _index, children: pages);
        // Backend connect na ho to har screen ke upar DEMO MODE banner.
        final Widget body = AnimatedBuilder(
          animation: state,
          builder: (BuildContext context, Widget? _) {
            if (!state.usingDemoData) return stack;
            return Column(
              children: <Widget>[
                SafeArea(
                  bottom: false,
                  child: DemoModeBanner(state: state),
                ),
                Expanded(child: stack),
              ],
            );
          },
        );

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
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenOrdersCount > 0,
                            label: Text('${state.unseenOrdersCount}'),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          selectedIcon: Badge(
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenOrdersCount > 0,
                            label: Text('${state.unseenOrdersCount}'),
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
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenQuotesCount > 0,
                            label: Text('${state.unseenQuotesCount}'),
                            child: const Icon(Icons.request_quote_outlined),
                          ),
                          selectedIcon: Badge(
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenQuotesCount > 0,
                            label: Text('${state.unseenQuotesCount}'),
                            child: const Icon(Icons.request_quote),
                          ),
                          label: const Text('Quotes'),
                        ),
                        NavigationRailDestination(
                          icon: Badge(
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenServicesCount > 0,
                            label: Text('${state.unseenServicesCount}'),
                            child: const Icon(Icons.handyman_outlined),
                          ),
                          selectedIcon: Badge(
                            backgroundColor: AppColors.orange,
                            textColor: Colors.white,
                            isLabelVisible: state.unseenServicesCount > 0,
                            label: Text('${state.unseenServicesCount}'),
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
              // 6 tabs chhote phone par: label kata na ho, isliye
              // narrow width par label font chhota.
              final double labelSize =
                  MediaQuery.sizeOf(context).width < 400 ? 10 : 12;
              return NavigationBarTheme(
                data: NavigationBarThemeData(
                  labelTextStyle: WidgetStatePropertyAll<TextStyle>(
                    TextStyle(fontSize: labelSize, fontWeight: FontWeight.w600),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _go,
                  backgroundColor: Colors.white,
                  indicatorColor: AppColors.mintSoft,
                  destinations: <NavigationDestination>[
                    const NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon:
                          Icon(Icons.dashboard, color: AppColors.orange),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenOrdersCount > 0,
                        label: Text('${state.unseenOrdersCount}'),
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: Badge(
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenOrdersCount > 0,
                        label: Text('${state.unseenOrdersCount}'),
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
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenQuotesCount > 0,
                        label: Text('${state.unseenQuotesCount}'),
                        child: const Icon(Icons.request_quote_outlined),
                      ),
                      selectedIcon: Badge(
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenQuotesCount > 0,
                        label: Text('${state.unseenQuotesCount}'),
                        child: const Icon(Icons.request_quote,
                            color: AppColors.orange),
                      ),
                      label: 'Quotes',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenServicesCount > 0,
                        label: Text('${state.unseenServicesCount}'),
                        child: const Icon(Icons.handyman_outlined),
                      ),
                      selectedIcon: Badge(
                        backgroundColor: AppColors.orange,
                        textColor: Colors.white,
                        isLabelVisible: state.unseenServicesCount > 0,
                        label: Text('${state.unseenServicesCount}'),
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
                ),
              );
            },
          ),
        );
      },
    );
  }
}
