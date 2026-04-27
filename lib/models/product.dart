import 'package:hive/hive.dart';
import 'cart_item.dart';

part 'product.g.dart';

@HiveType(typeId: 0)
class Product extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String barcode;

  @HiveField(3)
  double price;

  @HiveField(4)
  double costPrice;

  @HiveField(5)
  int stockQty;

  @HiveField(6)
  String category;

  @HiveField(7)
  String? imageUrl;

  @HiveField(8)
  bool isActive;

  Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.costPrice,
    required this.stockQty,
    required this.category,
    this.imageUrl,
    required this.isActive,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['code'],
        name: json['name'],
        barcode: json['barcode'] ?? '',
        price: json['price'].toDouble(),
        costPrice: json['cost'].toDouble(),
        stockQty: json['stockQty'],
        category: json['category'],
        imageUrl: json['imageUrl'],
        isActive: json['isActive'],
      );

  Map<String, dynamic> toJson() => {
        'code': id,
        'name': name,
        'barcode': barcode,
        'price': price,
        'cost': costPrice,
        'stockQty': stockQty,
        'category': category,
        'imageUrl': imageUrl,
        'isActive': isActive,
      };
}
