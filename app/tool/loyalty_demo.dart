// ignore_for_file: avoid_print
// Ch2: ทบทวนภาษา Dart ด้วยโจทย์ของแอปจริง (ไม่มี UI)
// รัน: fvm dart run tool/loyalty_demo.dart
import 'package:loyalty_shop/models/loyalty_card.dart';
import 'package:loyalty_shop/models/program.dart';

// จำลองการเรียก API ที่ต้องรอ (บท 5 จะเปลี่ยนเป็น dio จริง)
Future<List<int>> fetchPurchases() async {
  await Future.delayed(const Duration(milliseconds: 500));
  return [3, 5, 4, 8, 2]; // จำนวนไม้ที่ซื้อแต่ละวัน
}

Future<void> main() async {
  // 1) ตัวแปร: const = รู้ค่าตอน compile, final = กำหนดครั้งเดียว
  const pricePerStick = 5;
  const program = Program(
    id: 1,
    shopId: 1,
    name: 'หมาล่า 20 ไม้ แถม 1',
    unitLabel: 'ไม้',
    pointsRequired: 20,
    rewardName: 'หมาล่าหมู 1 ไม้',
  );
  print('กติกา: ${program.ruleText}');

  // 2) async / await + try/catch
  final List<int> purchases;
  try {
    purchases = await fetchPurchases();
  } catch (e) {
    print('โหลดข้อมูลไม่ได้: $e');
    return;
  }

  // 3) Collection: map / where / fold
  final totalSticks = purchases.fold<int>(0, (sum, q) => sum + q);
  final bigDays = purchases.where((q) => q >= 5).length;
  final receipts = purchases.map((q) => '$q ไม้ = ${q * pricePerStick} บาท').toList();
  receipts.forEach(print);
  print('รวม $totalSticks ไม้, วันที่ซื้อ ≥ 5 ไม้: $bigDays วัน');

  // 4) class + getter
  final card = LoyaltyCard(
    id: 1,
    points: totalSticks,
    updatedAt: DateTime.now(),
    program: program,
    shopId: 1,
    shopName: 'หมาล่าย่างลุงหมี',
  );
  print('แลกได้ ${card.rewardsAvailable} สิทธิ์, ขาดอีก ${card.remaining} ไม้ จะได้รางวัลถัดไป');

  // 5) Null safety: ?? และ ?.
  String? nickname; // ยังไม่ได้ตั้งชื่อเล่น
  print('สวัสดี ${nickname ?? 'ลูกค้า'} (ความยาวชื่อเล่น: ${nickname?.length ?? 0})');

  // 6) switch expression (Dart 3)
  final level = switch (totalSticks) {
    >= 50 => 'ลูกค้าประจำ',
    >= 20 => 'ขาประจำมือใหม่',
    _ => 'ลูกค้าใหม่',
  };
  print('ระดับ: $level');
}
