import 'json_utils.dart';

/// สินค้า/เมนูของร้าน
class Product {
  final int id;
  final int shopId;
  final String name;
  final double price;
  final String unitLabel;
  final String? imageUrl;
  final bool isActive;

  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    required this.price,
    this.unitLabel = 'ชิ้น',
    this.imageUrl,
    this.isActive = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: asInt(json['id']),
        shopId: asInt(json['shop_id']),
        name: json['name'] as String,
        price: asDouble(json['price']),
        unitLabel: (json['unit_label'] ?? 'ชิ้น') as String,
        imageUrl: json['image_url'] as String?,
        isActive: json['is_active'] != false,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'unit_label': unitLabel,
        'image_url': imageUrl,
        'is_active': isActive,
      };
}
