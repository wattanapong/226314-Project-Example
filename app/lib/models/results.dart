import 'json_utils.dart';
import 'loyalty_card.dart';
import 'point_transaction.dart';
import 'product.dart';
import 'program.dart';
import 'shop.dart';

/// ผลลัพธ์รวมหลาย model ที่ API ส่งกลับมาพร้อมกัน

class ShopDetail {
  final Shop shop;
  final List<Product> products;
  final List<Program> programs;
  const ShopDetail({required this.shop, this.products = const [], this.programs = const []});
}

class CardDetail {
  final LoyaltyCard card;
  final List<PointTransaction> transactions;
  const CardDetail({required this.card, this.transactions = const []});
}

/// แต้มของลูกค้า 1 กติกา (ผู้ขายเห็นหลังสแกน QR)
class ProgramBalance {
  final Program program;
  final int points;
  const ProgramBalance({required this.program, required this.points});
  int get rewardsAvailable => program.rewardsFor(points);
}

class MemberLookup {
  final int customerId;
  final String customerName;
  final String memberCode;
  final List<ProgramBalance> balances;
  const MemberLookup({
    required this.customerId,
    required this.customerName,
    required this.memberCode,
    this.balances = const [],
  });

  factory MemberLookup.fromJson(Map<String, dynamic> j) {
    final c = j['customer'] as Map<String, dynamic>;
    return MemberLookup(
      customerId: asInt(c['id']),
      customerName: c['name'] as String,
      memberCode: c['member_code'] as String,
      balances: [
        for (final p in (j['programs'] as List<dynamic>))
          ProgramBalance(
            program: Program.fromJson(p as Map<String, dynamic>),
            points: asInt(p['points']),
          ),
      ],
    );
  }
}

/// ผลจาก earn / redeem
class PointResult {
  final String message;
  final int points;
  final int rewardsAvailable;
  const PointResult({required this.message, required this.points, required this.rewardsAvailable});

  factory PointResult.fromJson(Map<String, dynamic> j) {
    final m = j['membership'] as Map<String, dynamic>;
    return PointResult(
      message: j['message'] as String,
      points: asInt(m['points']),
      rewardsAvailable: asInt(m['rewards_available']),
    );
  }
}

/// ลูกค้าของร้าน (1 แถว = 1 บัตร)
class ShopCustomer {
  final int userId;
  final String name;
  final String memberCode;
  final String programName;
  final String unitLabel;
  final int pointsRequired;
  final int points;
  final int totalEarned;
  final DateTime updatedAt;

  const ShopCustomer({
    required this.userId,
    required this.name,
    required this.memberCode,
    required this.programName,
    required this.unitLabel,
    required this.pointsRequired,
    required this.points,
    this.totalEarned = 0,
    required this.updatedAt,
  });

  factory ShopCustomer.fromJson(Map<String, dynamic> j) => ShopCustomer(
        userId: asInt(j['id']),
        name: j['name'] as String,
        memberCode: j['member_code'] as String,
        programName: j['program_name'] as String,
        unitLabel: j['unit_label'] as String,
        pointsRequired: asInt(j['points_required'], 1),
        points: asInt(j['points']),
        totalEarned: asInt(j['total_earned']),
        updatedAt: asDate(j['updated_at']),
      );
}
