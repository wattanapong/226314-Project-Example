import 'json_utils.dart';
import 'program.dart';

/// บัตรสะสมแต้มของลูกค้า 1 ใบ = 1 กติกาของ 1 ร้าน
class LoyaltyCard {
  final int id;
  final int points; // แต้มคงเหลือ (สะสมต่อเนื่อง)
  final int totalEarned;
  final int totalRedeemed;
  final DateTime updatedAt;
  final Program program;
  final int shopId;
  final String shopName;
  final String shopCategory;
  final String? shopImageUrl;

  const LoyaltyCard({
    required this.id,
    required this.points,
    this.totalEarned = 0,
    this.totalRedeemed = 0,
    required this.updatedAt,
    required this.program,
    required this.shopId,
    required this.shopName,
    this.shopCategory = 'อาหาร',
    this.shopImageUrl,
  });

  factory LoyaltyCard.fromJson(Map<String, dynamic> json) => LoyaltyCard(
        id: asInt(json['id']),
        points: asInt(json['points']),
        totalEarned: asInt(json['total_earned']),
        totalRedeemed: asInt(json['total_redeemed']),
        updatedAt: asDate(json['updated_at']),
        program: Program.fromJson({
          'id': json['program_id'],
          'shop_id': json['shop_id'],
          'name': json['program_name'],
          'earn_mode': json['earn_mode'],
          'unit_label': json['unit_label'],
          'amount_per_point': json['amount_per_point'],
          'points_required': json['points_required'],
          'reward_name': json['reward_name'],
        }),
        shopId: asInt(json['shop_id']),
        shopName: (json['shop_name'] ?? '') as String,
        shopCategory: (json['shop_category'] ?? 'อาหาร') as String,
        shopImageUrl: json['shop_image_url'] as String?,
      );

  /// แปลงกลับเป็น JSON รูปแบบเดียวกับ GET /api/me/cards (ใช้เก็บลง SQLite ในบท 6)
  Map<String, dynamic> toJson() => {
        'id': id,
        'points': points,
        'total_earned': totalEarned,
        'total_redeemed': totalRedeemed,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'program_id': program.id,
        'program_name': program.name,
        'earn_mode': program.earnMode.name,
        'unit_label': program.unitLabel,
        'amount_per_point': program.amountPerPoint,
        'points_required': program.pointsRequired,
        'reward_name': program.rewardName,
        'shop_id': shopId,
        'shop_name': shopName,
        'shop_category': shopCategory,
        'shop_image_url': shopImageUrl,
      };

  int get rewardsAvailable => program.rewardsFor(points);

  /// แต้มในรอบปัจจุบัน (0..pointsRequired-1) ใช้วาดดวงตราประทับ
  int get pointsInRound => points % program.pointsRequired;

  /// ขาดอีกกี่แต้มจะได้รางวัลถัดไป
  int get remaining => program.pointsRequired - pointsInRound;

  /// ความคืบหน้า 0.0–1.0 ของรอบปัจจุบัน
  double get progress => pointsInRound / program.pointsRequired;
}
