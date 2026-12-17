import 'json_utils.dart';

enum TxType { earn, redeem, adjust }

/// ประวัติการให้แต้ม (earn) / แลกรางวัล (redeem)
class PointTransaction {
  final int id;
  final TxType type;
  final int points; // + earn, - redeem
  final double? qty;
  final double? amount;
  final String? note;
  final DateTime createdAt;
  // ฟิลด์เพิ่มเติมเมื่อดูจากฝั่งร้าน
  final String? customerName;
  final String? memberCode;
  final String? programName;
  final String? unitLabel;

  const PointTransaction({
    required this.id,
    required this.type,
    required this.points,
    this.qty,
    this.amount,
    this.note,
    required this.createdAt,
    this.customerName,
    this.memberCode,
    this.programName,
    this.unitLabel,
  });

  factory PointTransaction.fromJson(Map<String, dynamic> json) => PointTransaction(
        id: asInt(json['id']),
        type: TxType.values.firstWhere((t) => t.name == json['type'], orElse: () => TxType.adjust),
        points: asInt(json['points']),
        qty: asDoubleOrNull(json['qty']),
        amount: asDoubleOrNull(json['amount']),
        note: json['note'] as String?,
        createdAt: asDate(json['created_at']),
        customerName: json['customer_name'] as String?,
        memberCode: json['member_code'] as String?,
        programName: json['program_name'] as String?,
        unitLabel: json['unit_label'] as String?,
      );

  bool get isEarn => type == TxType.earn;
}
