import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_shop/main.dart';

void main() {
  testWidgets('แสดงชื่อแอป', (tester) async {
    await tester.pumpWidget(const LoyaltyApp());
    expect(find.text('Loyalty Shop'), findsOneWidget);
  });
}
