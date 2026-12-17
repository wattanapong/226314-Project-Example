import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_shop/models/loyalty_card.dart';
import 'package:loyalty_shop/models/member.dart';
import 'package:loyalty_shop/models/program.dart';
import 'package:loyalty_shop/models/shop.dart';

// fvm flutter test test/models_test.dart
void main() {
  const mala = Program(
    id: 1,
    shopId: 1,
    name: 'ซื้อครบ 20 ไม้ แถม 1 ไม้',
    unitLabel: 'ไม้',
    pointsRequired: 20,
    rewardName: 'หมาล่าหมู 1 ไม้',
  );
  const tea = Program(
    id: 2,
    shopId: 1,
    name: 'ทุก 50 บาท = 1 แต้ม',
    earnMode: EarnMode.amount,
    amountPerPoint: 50,
    pointsRequired: 10,
    rewardName: 'ชาไทย 1 แก้ว',
  );

  group('Program.pointsFor', () {
    test('โหมด unit: ได้แต้มเท่าจำนวนที่ซื้อ', () {
      expect(mala.pointsFor(qty: 12), 12);
      expect(mala.pointsFor(qty: null), 0);
    });
    test('โหมด amount: ปัดเศษลง', () {
      expect(tea.pointsFor(amount: 175), 3); // 175 / 50 = 3.5 → 3
      expect(tea.pointsFor(amount: 49), 0);
    });
  });

  test('สะสมข้ามการซื้อ: 12 + 9 ไม้ = 21 → แลกได้ 1 เหลือ 1', () {
    final purchases = [12, 9];
    final total = purchases.fold<int>(0, (sum, q) => sum + mala.pointsFor(qty: q));
    expect(total, 21);
    expect(mala.rewardsFor(total), 1);
    expect(total - mala.rewardsFor(total) * mala.pointsRequired, 1);
  });

  test('LoyaltyCard: ความคืบหน้าของรอบปัจจุบัน', () {
    final card = LoyaltyCard(
      id: 1,
      points: 25,
      updatedAt: DateTime(2026, 12, 17),
      program: mala,
      shopId: 1,
      shopName: 'หมาล่าย่างลุงหมี',
    );
    expect(card.rewardsAvailable, 1);
    expect(card.pointsInRound, 5);
    expect(card.remaining, 15);
    expect(card.progress, closeTo(0.25, 1e-9));
  });

  test('fromJson อ่านข้อมูลจาก server ได้', () {
    final m = Member.fromJson({
      'id': 3,
      'name': 'Somchai',
      'email': 'somchai@up.ac.th',
      'role': 'seller',
      'member_code': 'M7WX9MRX',
    });
    expect(m.role, Role.seller);
    expect(m.role.label, 'ผู้ขาย');
    expect(m.phone, isNull);

    final s = Shop.fromJson({
      'id': 9,
      'name': 'หมาล่า',
      'status': 'pending',
      'programs': [
        {'id': 1, 'name': 'x', 'unit_label': 'ไม้', 'points_required': 20, 'reward_name': 'ฟรี 1 ไม้'},
      ],
    });
    expect(s.status, ShopStatus.pending);
    expect(s.programs.single.shopId, 9);
    expect(s.programs.single.ruleText, 'ซื้อครบ 20 ไม้ รับ ฟรี 1 ไม้');
  });
}
