import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:focus/providers/navigation_provider.dart';
import 'dashboard/dashboard_screen.dart';
import 'billing/billing_hub_screen.dart';
import 'orders/orders_screen.dart';
import 'more/more_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    BillingHubScreen(),
    OrdersScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navigationProvider = Provider.of<NavigationProvider>(context);
    final _currentIndex = navigationProvider.currentIndex;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          navigationProvider.setIndex(index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Billing'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Sales Orders'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }
}
