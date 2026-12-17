import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_shop/app.dart';
import 'package:loyalty_shop/state/auth_state.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('ยังไม่ login → ไปหน้าเข้าสู่ระบบ', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(create: (_) => AuthState()..init(), child: const LoyaltyApp()),
    );
    expect(find.text('Loyalty Shop'), findsOneWidget); // Splash
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('เข้าสู่ระบบ'), findsWidgets);
  });
}
