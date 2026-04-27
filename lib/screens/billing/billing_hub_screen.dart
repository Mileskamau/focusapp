import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:focus/providers/navigation_provider.dart';
import 'package:focus/screens/billing/billing_screen.dart';

class BillingHubScreen extends StatefulWidget {
  const BillingHubScreen({super.key});

  @override
  State<BillingHubScreen> createState() => _BillingHubScreenState();
}

class _BillingHubScreenState extends State<BillingHubScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'new_billing':
                  // Clear cart and start new billing
                  Navigator.pushNamed(context, '/billing');
                  break;
                case 'view_all':
                  Navigator.pushNamed(context, '/view_all_billings');
                  break;
                case 'orders':
                  Provider.of<NavigationProvider>(context, listen: false).setIndex(2);
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(
                value: 'new_billing',
                child: Row(
                  children: [
                    Icon(Icons.add_shopping_cart, size: 20),
                    SizedBox(width: 12),
                    Text('New Billing'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'orders',
                child: Row(
                  children: [
                    Icon(Icons.receipt_long, size: 20),
                    SizedBox(width: 12),
                    Text('Orders'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'view_all',
                child: Row(
                  children: [
                    Icon(Icons.history, size: 20),
                    SizedBox(width: 12),
                    Text('View All Billings'),
                  ],
                ),
              ),
            ],
            icon: const Icon(Icons.arrow_drop_down),
            tooltip: 'Select billing option',
          ),
        ],
      ),
      body: const BillingScreen(),
    );
  }
}
