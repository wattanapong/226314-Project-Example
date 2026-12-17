import 'json_utils.dart';

/// วิธีนับแต้ม: ตามจำนวนชิ้น หรือ ตามยอดเงิน
enum EarnMode { unit, amount }

/// กติกาสะสมแต้มที่ผู้ขายตั้งเอง
/// ตัวอย่าง: หมาล่าไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้ (สะสมยอดข้ามวันได้)
class Program {
  final int id;
  final int shopId;
  final String name;
  final EarnMode earnMode;
  final String unitLabel; // หน่วยของแต้ม เช่น 'ไม้', 'แก้ว', 'แต้ม'
  final double? amountPerPoint; // ใช้เฉพาะ EarnMode.amount: กี่บาทได้ 1 แต้ม
  final int pointsRequired; // สะสมครบเท่าไรแลกได้ 1 สิทธิ์
  final String rewardName;
  final int? productId;
  final bool isActive;

  const Program({
    required this.id,
    required this.shopId,
    required this.name,
    this.earnMode = EarnMode.unit,
    this.unitLabel = 'แต้ม',
    this.amountPerPoint,
    required this.pointsRequired,
    required this.rewardName,
    this.productId,
    this.isActive = true,
  });

  factory Program.fromJson(Map<String, dynamic> json) => Program(
        id: asInt(json['id']),
        shopId: asInt(json['shop_id']),
        name: json['name'] as String,
        earnMode: json['earn_mode'] == 'amount' ? EarnMode.amount : EarnMode.unit,
        unitLabel: (json['unit_label'] ?? 'แต้ม') as String,
        amountPerPoint: asDoubleOrNull(json['amount_per_point']),
        pointsRequired: asInt(json['points_required'], 1),
        rewardName: (json['reward_name'] ?? '') as String,
        productId: json['product_id'] == null ? null : asInt(json['product_id']),
        isActive: json['is_active'] != false,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'earn_mode': earnMode.name,
        'unit_label': unitLabel,
        'amount_per_point': amountPerPoint,
        'points_required': pointsRequired,
        'reward_name': rewardName,
        'product_id': productId,
        'is_active': isActive,
      };

  /// แต้มที่ได้จากการซื้อ 1 ครั้ง (กติกาเดียวกับ server)
  int pointsFor({int? qty, double? amount}) {
    if (earnMode == EarnMode.amount) {
      if (amount == null || amount <= 0 || amountPerPoint == null) return 0;
      return amount ~/ amountPerPoint!; // ~/ = หารเอาจำนวนเต็ม
    }
    return (qty == null || qty < 0) ? 0 : qty;
  }

  /// มีแต้ม [points] แลกรางวัลได้กี่สิทธิ์
  int rewardsFor(int points) => points ~/ pointsRequired;

  /// ข้อความกติกาแบบอ่านง่าย
  String get ruleText => switch (earnMode) {
        EarnMode.unit => 'ซื้อครบ $pointsRequired $unitLabel รับ $rewardName',
        EarnMode.amount =>
          'ทุก ${amountPerPoint?.toStringAsFixed(0)} บาท = 1 $unitLabel ครบ $pointsRequired $unitLabel รับ $rewardName',
      };
}
