import 'package:hive/hive.dart';
import 'package:focus/models/product.dart';
import 'package:focus/models/customer.dart';
import 'package:focus/models/cart_item.dart';
import 'package:focus/models/order.dart';
import 'package:focus/utils/constants.dart';

class DatabaseService {
  static late Box<Product> _productsBox;
  static late Box<Customer> _customersBox;
  static late Box<CartItem> _cartBox;
  static late Box<Order> _ordersBox;
  static late Box<Order> _pendingOrdersBox;
  static late Box<Map> _settingsBox;
  static late Box<Order> _heldOrdersBox;

  static Future<void> init() async {
    if (!Hive.isAdapterRegistered(ProductAdapter().typeId)) {
      Hive.registerAdapter(ProductAdapter());
    }
    if (!Hive.isAdapterRegistered(CartItemAdapter().typeId)) {
      Hive.registerAdapter(CartItemAdapter());
    }
    if (!Hive.isAdapterRegistered(OrderAdapter().typeId)) {
      Hive.registerAdapter(OrderAdapter());
    }
    if (!Hive.isAdapterRegistered(CustomerAdapter().typeId)) {
      Hive.registerAdapter(CustomerAdapter());
    }

    _productsBox = await Hive.openBox<Product>('products');
    _customersBox = await Hive.openBox<Customer>('customers');
    _cartBox = await Hive.openBox<CartItem>('cart');
    _ordersBox = await Hive.openBox<Order>('orders');
    _pendingOrdersBox = await Hive.openBox<Order>('pending_orders');
    _settingsBox = await Hive.openBox<Map>('settings');
    _heldOrdersBox = await Hive.openBox<Order>('held_orders');

    if (_productsBox.isEmpty) {
      _seedData();
    }
  }

  static void _seedData() {
    final sampleProducts = [
      Product(
        id: 'p1',
        name: 'Amul Toned Milk',
        barcode: '8901060001536',
        price: 28.0,
        costPrice: 22.0,
        stockQty: 50,
        category: 'Dairy',
        isActive: true,
      ),
      Product(
        id: 'p2',
        name: 'Britannia Brown Bread',
        barcode: '8901037126082',
        price: 42.0,
        costPrice: 35.0,
        stockQty: 30,
        category: 'Bakery',
        isActive: true,
      ),
      Product(
        id: 'p3',
        name: 'Tata Salt',
        barcode: '8901790103017',
        price: 28.0,
        costPrice: 20.0,
        stockQty: 100,
        category: 'Groceries',
        isActive: true,
      ),
      Product(
        id: 'p4',
        name: 'Surf Excel Refill',
        barcode: '8901037273012',
        price: 85.0,
        costPrice: 65.0,
        stockQty: 25,
        category: 'Personal Care',
        isActive: true,
      ),
      Product(
        id: 'p5',
        name: 'Parle-G Biscuits',
        barcode: '8908005017044',
        price: 52.0,
        costPrice: 40.0,
        stockQty: 200,
        category: 'Snacks',
        isActive: true,
      ),
      Product(
        id: 'p6',
        name: 'Maggi Noodles',
        barcode: '8908008531665',
        price: 14.0,
        costPrice: 10.0,
        stockQty: 150,
        category: 'Snacks',
        isActive: true,
      ),
      Product(
        id: 'p7',
        name: 'Coca Cola 750ml',
        barcode: '5000382965434',
        price: 45.0,
        costPrice: 35.0,
        stockQty: 80,
        category: 'Beverages',
        isActive: true,
      ),
      Product(
        id: 'p8',
        name: 'Pringles',
        barcode: '3800093431359',
        price: 115.0,
        costPrice: 90.0,
        stockQty: 40,
        category: 'Snacks',
        isActive: true,
      ),
    ];

    for (var p in sampleProducts) {
      _productsBox.put(p.id, p);
    }
  }

  static Box<Product> getProducts() => _productsBox;
  static Box<Customer> getCustomers() => _customersBox;
  static Box<CartItem> getCart() => _cartBox;
  static Box<Order> getOrders() => _ordersBox;
  static Box<Order> getPendingOrders() => _pendingOrdersBox;
  static Box<Map> getSettings() => _settingsBox;
  static Box<Order> getHeldOrders() => _heldOrdersBox;

  static List<Product> getTopSellingProducts({int limit = 5}) {
    final orders = _ordersBox.values.toList();
    final Map<String, int> salesCount = {};
    
    for (var order in orders) {
      if (order.status == AppConstants.statusCompleted) {
        for (var item in order.items) {
          final productId = item.product.id;
          salesCount[productId] = (salesCount[productId] ?? 0) + item.quantity;
        }
      }
    }
    
    final products = _productsBox.values.toList();
    products.sort((a, b) {
      final aCount = salesCount[a.id] ?? 0;
      final bCount = salesCount[b.id] ?? 0;
      return bCount.compareTo(aCount); // descending
    });
    
    return products.take(limit).toList();
  }

  static void clearAll() {
    _productsBox.clear();
    _customersBox.clear();
    _cartBox.clear();
    _ordersBox.clear();
    _pendingOrdersBox.clear();
    _settingsBox.clear();
    _heldOrdersBox.clear();
  }
}
