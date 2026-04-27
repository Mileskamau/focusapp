import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:focus/services/database_service.dart';
import 'package:focus/services/auth_service.dart';
import 'package:focus/services/session_service.dart';
import 'package:focus/services/scanner_service.dart';
import 'package:focus/models/product.dart';
import 'package:focus/models/cart_item.dart';
import 'package:focus/theme/app_theme.dart';
import 'package:focus/utils/constants.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'scanner_selection_dialog.dart';
import 'package:focus/screens/camera_scanner/camera_scanner_screen.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final AuthService _auth = AuthService();
  final SessionService _session = SessionService();
  final TextEditingController _searchController = TextEditingController();
  final Uuid _uuid = const Uuid();
  final TextEditingController _memberNameController = TextEditingController();
  final TextEditingController _memberPhoneController = TextEditingController();

  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  List<CartItem> _cart = [];
  Map<String, CartItem> _cartMap = {};
  String _selectedCategory = 'All';
  List<String> _categories = ['All'];
  int _cartItemCount = 0;
  double _cartTotal = 0;
  final ValueNotifier<int> _cartVersion = ValueNotifier<int>(0);
  
  ScannerService? _scannerService;
  String? _activeScanner;
  StreamSubscription<String>? _barcodeSubscription;
  bool _isCameraScannerOpen = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadCart();
    _searchController.addListener(_filterProducts);
    _session.resetTimer();
    _initScannerService();
  }

  Future<void> _initScannerService() async {
    _scannerService = Provider.of<ScannerService>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _activeScanner = prefs.getString('last_scanner');
    });
    _barcodeSubscription = _scannerService!.barcodeStream.listen((barcode) {
      if (mounted) {
        _handleBarcodeScanned(barcode);
      }
    });
  }

  @override
  void dispose() {
    _barcodeSubscription?.cancel();
    _searchController.dispose();
    _memberNameController.dispose();
    _memberPhoneController.dispose();
    super.dispose();
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredProducts = _products.where((p) {
        final matchesSearch = p.name.toLowerCase().contains(query) ||
            p.barcode.toLowerCase().contains(query);
        final matchesCategory = _selectedCategory == 'All' || p.category == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  void _selectCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _filterProducts();
    });
  }

  Future<void> _loadProducts() async {
    final box = DatabaseService.getProducts();
    final categories = box.values
        .map((p) => p.category)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    categories.insert(0, 'All');
    setState(() {
      _products = box.values.toList();
      _filteredProducts = _products;
      _categories = categories;
    });
  }

  Future<void> _loadCart() async {
    final box = DatabaseService.getCart();
    setState(() {
      _cart = box.values.toList();
      _buildCartMap();
      _updateTotals();
    });
  }

  void _buildCartMap() {
    _cartMap = {};
    for (var item in _cart) {
      _cartMap[item.product.id] = item;
    }
  }

  void _updateTotals() {
    _cartItemCount = _cart.fold(0, (sum, item) => sum + item.quantity);
    _cartTotal = _cart.fold(0, (sum, item) => sum + item.total);
    _cartVersion.value++;
  }

  Future<void> _addToCart(Product product) async {
    final cartBox = DatabaseService.getCart();
    final existingIdx = _cart.indexWhere((c) => c.product.id == product.id);
    CartItem newItem;
    
    if (existingIdx >= 0) {
      final current = _cart[existingIdx];
      if (current.quantity >= product.stockQty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Only ${product.stockQty} in stock'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(milliseconds: 800),
            ),
          );
        }
        return;
      }
      newItem = CartItem(
        product: product,
        quantity: current.quantity + 1,
        discount: current.discount,
      );
      _cart[existingIdx] = newItem;
      _cartMap[product.id] = newItem;
    } else {
      if (product.stockQty <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Out of stock'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      newItem = CartItem(product: product, quantity: 1, discount: 0);
      _cart.add(newItem);
      _cartMap[product.id] = newItem;
    }
    
    await cartBox.put(product.id, newItem);
    _updateTotals();
    if (mounted) {
      setState(() {});
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _removeFromCart(Product product) async {
    final cartBox = DatabaseService.getCart();
    final idx = _cart.indexWhere((c) => c.product.id == product.id);
    if (idx < 0) return;

    setState(() {
      final current = _cart[idx];
      if (current.quantity > 1) {
        _cart[idx] = CartItem(
          product: product,
          quantity: current.quantity - 1,
          discount: current.discount,
        );
        _cartMap[product.id] = _cart[idx];
      } else {
        _cart.removeAt(idx);
        _cartMap.remove(product.id);
      }
      _updateTotals();
    });

    if (idx < _cart.length) {
      final updatedItem = _cart[idx];
      await cartBox.put(product.id, updatedItem);
    } else {
      await cartBox.delete(product.id);
    }
    
    if (mounted) {
      HapticFeedback.lightImpact();
    }
  }

  int getCartQuantity(Product product) {
    return _cartMap[product.id]?.quantity ?? 0;
  }

  void _handleBarcodeScanned(String barcode) {
    if (_isCameraScannerOpen) return;
    _addProductByBarcode(barcode);
  }

  Future<void> _addProductByBarcode(String barcode) async {
    try {
      final product = _products.firstWhere((p) => p.barcode == barcode);
      await _addToCart(product);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${product.name}'),
            duration: const Duration(milliseconds: 800),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product not found: $barcode'),
            duration: const Duration(milliseconds: 1500),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _getScannerDisplayName() {
    if (_activeScanner == null) return 'None';
    if (_activeScanner == ScannerService.camera) return 'Camera';
    if (_activeScanner!.startsWith(ScannerService.bluetoothPrefix)) return 'Bluetooth';
    if (_activeScanner == ScannerService.usb) return 'USB';
    if (_activeScanner!.startsWith(ScannerService.wifiPrefix)) return 'Wi-Fi';
    return _activeScanner!;
  }

  Future<void> _showScannerSelection() async {
    _isCameraScannerOpen = false;
    final result = await showModalBottomSheet<bool?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ScannerSelectionDialog(onScannerSelected: null),
    );
    if (result == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _activeScanner = prefs.getString('last_scanner');
      });
      if (_activeScanner == ScannerService.camera) {
        _openCameraScanner();
      }
    }
  }

  Future<void> _openCameraScanner() async {
    if (!mounted) return;
    setState(() => _isCameraScannerOpen = true);
    final result = await Navigator.pushNamed(
      context,
      '/camera_scanner',
      arguments: {'title': 'Scan Product Barcode'},
    );
    setState(() => _isCameraScannerOpen = false);
    if (result is String && result.isNotEmpty) {
      await _addProductByBarcode(result);
    }
  }

  Future<void> _showAddMemberDialog() async {
    _memberNameController.clear();
    _memberPhoneController.clear();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Member', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Member Name', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            TextField(
              controller: _memberNameController,
              decoration: InputDecoration(
                hintText: 'Enter name',
                prefixIcon: const Icon(Icons.person_outline, size: 18),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            const Text('Phone Number', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            TextField(
              controller: _memberPhoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'Enter phone number',
                prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          ElevatedButton(
            onPressed: () {
              final name = _memberNameController.text.trim();
              final phone = _memberPhoneController.text.trim();

              if (name.isEmpty || phone.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please fill all fields'), behavior: SnackBarBehavior.floating),
                );
                return;
              }

              // Save member to Hive (assuming a Member model exists or using a simple map)
              // For now, we'll store in SharedPreferences as a simple list
              _saveMember(name, phone);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Member added successfully'), behavior: SnackBarBehavior.floating, duration: Duration(seconds: 2)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryTeal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Add', style: TextStyle(fontSize: 13, color: Colors.white)),
          ),
        ],
        actionsPadding: const EdgeInsets.only(right: 12, bottom: 12),
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      ),
    );
  }

  Future<void> _saveMember(String name, String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final membersJson = prefs.getStringList('members') ?? [];
      final memberId = _uuid.v4();
      final member = {'id': memberId, 'name': name, 'phone': phone};
      membersJson.add(member.toString());
      await prefs.setStringList('members', membersJson);
    } catch (e) {
      debugPrint('Error saving member: $e');
    }
  }

  Color _getStockColor(int stockQty) {
    if (stockQty == 0) return Colors.grey;
    if (stockQty <= 3) return Colors.red;
    if (stockQty <= 8) return Colors.orange;
    if (stockQty <= 15) return Colors.blue;
    return Colors.green;
  }

  Widget _buildProductCard(Product product) {
    final inStock = product.stockQty > 0;
    final cartQty = getCartQuantity(product);
    final canAdd = inStock && cartQty < product.stockQty;
    final lineTotal = product.price * cartQty;

    return GestureDetector(
      onTap: () {
        if (canAdd) {
          _addToCart(product);
        } else if (!inStock) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${product.name} out of stock'), behavior: SnackBarBehavior.floating),
            );
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: inStock ? Colors.grey.shade300 : Colors.red.shade200,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: inStock
                        ? [_getStockColor(product.stockQty).withOpacity(0.1), _getStockColor(product.stockQty).withOpacity(0.04)]
                        : [Colors.grey.shade100, Colors.grey.shade50],
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(Icons.inventory_2, size: 30, color: _getStockColor(product.stockQty).withOpacity(0.35)),
                    ),
                    if (!inStock)
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                          ),
                          child: Center(
                            child: Text('SOLD OUT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 0.5)),
                          ),
                        ),
                      ),
                    if (inStock && product.stockQty <= 5)
                      Positioned(
                        top: 3,
                        right: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: Colors.orange.shade300, width: 0.5),
                          ),
                          child: Text('L${product.stockQty}', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: Colors.orange.shade800)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11, height: 1.15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppConstants.currencySymbol}${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.primaryTeal, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Remove
                        if (cartQty > 0)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _removeFromCart(product),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.remove, size: 14, color: Colors.red),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 20, height: 20),
                        // Qty badge
                        if (cartQty > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryTeal.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.2), width: 0.5),
                            ),
                            child: Text('$cartQty', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryTeal)),
                          )
                        else
                          const Text('0', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
                        // Add
                        if (canAdd)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _addToCart(product),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(color: AppTheme.primaryTeal.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.add, size: 14, color: AppTheme.primaryTeal),
                              ),
                            ),
                          )
                        else if (!inStock)
                          const Icon(Icons.block, size: 14, color: Colors.grey)
                        else
                          const SizedBox(width: 20, height: 20),
                      ],
                    ),
                    if (cartQty > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 9, color: Colors.grey)),
                          Text('${AppConstants.currencySymbol}${lineTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.green)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        minChildSize: 0.4,
        builder: (context, scrollController) => ValueListenableBuilder<int>(
          valueListenable: _cartVersion,
          builder: (context, _, __) => _buildCartSheetBody(scrollController),
        ),
      ),
    );
  }

  Widget _buildCartSheetBody(ScrollController scrollController) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cart ($_cartItemCount)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                IconButton(icon: const Icon(Icons.close), visualDensity: VisualDensity.compact, onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _cart.isEmpty
                ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey), SizedBox(height: 12), Text('Cart is empty')]))
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _cart.length,
                    itemBuilder: (context, index) {
                      final item = _cart[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey.shade200)),
                        child: ListTile(
                          dense: true,
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(color: AppTheme.primaryTeal.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: Icon(Icons.inventory_2, size: 20, color: AppTheme.primaryTeal),
                          ),
                          title: Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${AppConstants.currencySymbol}${item.product.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, size: 18),
                                onPressed: () => _removeFromCart(item.product),
                                color: Colors.red,
                              ),
                              Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline, size: 18),
                                onPressed: () => _addToCart(item.product),
                                color: AppTheme.primaryTeal,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8, offset: const Offset(0, -2))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal', style: TextStyle(fontSize: 13)),
                    Text('${AppConstants.currencySymbol}${_cartTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tax (18%)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text('${AppConstants.currencySymbol}${(_cartTotal * 0.1).toStringAsFixed(2)}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const Divider(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                      '${AppConstants.currencySymbol}${(_cartTotal * 1.1).toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.primaryTeal),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _cart.isNotEmpty
                        ? () {
                            Navigator.pop(context);
                            Navigator.pushNamed(context, '/payment');
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Proceed to Payment', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (_activeScanner != null && _activeScanner != ScannerService.camera) {
          _scannerService?.handleKeyEvent(event);
        }
        return KeyEventResult.handled;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(''),
          actions: [
            Stack(
              children: [
                IconButton(icon: const Icon(Icons.shopping_cart), onPressed: _showCart),
                if (_cartItemCount > 0)
                  Positioned(
                    right: 6, top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text('$_cartItemCount', style: const TextStyle(color: Colors.white, fontSize: 9), textAlign: TextAlign.center),
                    ),
                  ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search or scan',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: IconButton(icon: const Icon(Icons.qr_code_scanner, size: 18), onPressed: _showScannerSelection),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.add, size: 20),
                    onPressed: () {
                      _showAddMemberDialog();
                    },
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.filter_list, size: 20),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) => Container(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Categories', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _categories.map((cat) {
                                  return FilterChip(
                                    label: Text(cat, style: const TextStyle(fontSize: 10.5)),
                                    selected: _selectedCategory == cat,
                                    onSelected: (selected) {
                                      setState(() => _selectedCategory = cat);
                                      _filterProducts();
                                      Navigator.pop(context);
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            if (_activeScanner != null && _activeScanner != ScannerService.camera)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryTeal.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.scanner, size: 11, color: AppTheme.primaryTeal),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          _getScannerDisplayName(),
                          style: TextStyle(fontSize: 10, color: AppTheme.primaryTeal, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 3),
                      InkWell(onTap: _showScannerSelection, child: Icon(Icons.edit, size: 11, color: AppTheme.primaryTeal)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              height: 32,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: FilterChip(
                      label: Text(category, style: const TextStyle(fontSize: 10.5)),
                      selected: _selectedCategory == category,
                      onSelected: (selected) => _selectCategory(category),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _filteredProducts.isEmpty
                  ? const Center(child: Text('No products found'))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 600;
                        final crossAxisCount = isWide ? 4 : 3;
                        final childAspectRatio = isWide ? 0.60 : 0.70;
                        final hPad = isWide ? 14.0 : 12.0;
                        return GridView.builder(
                          padding: EdgeInsets.symmetric(horizontal: hPad),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: childAspectRatio,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: _filteredProducts.length,
                          itemBuilder: (context, index) => _buildProductCard(_filteredProducts[index]),
                        );
                      },
                    ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCart,
          backgroundColor: AppTheme.primaryTeal,
          icon: const Icon(Icons.shopping_cart, size: 18),
          label: Text('Cart ($_cartItemCount)', style: const TextStyle(fontSize: 13)),
        ),
      ),
    );
  }
}
