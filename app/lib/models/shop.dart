import 'json_utils.dart';
import 'program.dart';

enum ShopStatus { pending, approved, rejected, suspended }

extension ShopStatusLabel on ShopStatus {
  String get label => switch (this) {
        ShopStatus.pending => 'รออนุมัติ',
        ShopStatus.approved => 'เปิดให้บริการ',
        ShopStatus.rejected => 'ไม่อนุมัติ',
        ShopStatus.suspended => 'ระงับชั่วคราว',
      };
}

const shopCategories = ['อาหาร', 'เครื่องดื่ม', 'ของหวาน', 'ร้านค้าทั่วไป', 'บริการ'];

class Shop {
  final int id;
  final int ownerId;
  final String name;
  final String description;
  final String category;
  final String? phone;
  final String? address;
  final double? lat;
  final double? lng;
  final String? imageUrl;
  final ShopStatus status;
  final List<Program> programs; // สรุปกติกา (หน้ารายการร้าน)
  final String? ownerName; // admin เห็นชื่อเจ้าของร้าน

  const Shop({
    required this.id,
    this.ownerId = 0,
    required this.name,
    this.description = '',
    this.category = 'อาหาร',
    this.phone,
    this.address,
    this.lat,
    this.lng,
    this.imageUrl,
    this.status = ShopStatus.approved,
    this.programs = const [],
    this.ownerName,
  });

  factory Shop.fromJson(Map<String, dynamic> json) => Shop(
        id: asInt(json['id']),
        ownerId: asInt(json['owner_id']),
        name: json['name'] as String,
        description: (json['description'] ?? '') as String,
        category: (json['category'] ?? 'อาหาร') as String,
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        lat: asDoubleOrNull(json['lat']),
        lng: asDoubleOrNull(json['lng']),
        imageUrl: json['image_url'] as String?,
        status: ShopStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => ShopStatus.approved,
        ),
        programs: [
          for (final p in (json['programs'] as List<dynamic>? ?? const []))
            Program.fromJson({'shop_id': json['id'], ...(p as Map<String, dynamic>)}),
        ],
        ownerName: json['owner_name'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'category': category,
        'phone': phone,
        'address': address,
        'lat': lat,
        'lng': lng,
        'image_url': imageUrl,
      };
}
