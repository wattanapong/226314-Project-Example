import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_shop/app.dart';

void main() {
  testWidgets('เปิดแอปเห็นหน้ารวมหน้าจอ', (tester) async {
    await tester.pumpWidget(const LoyaltyApp());
    expect(find.text('หน้าจอทั้งหมด (บท 3)'), findsOneWidget);
  });
}
