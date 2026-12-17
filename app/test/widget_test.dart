import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_shop/app.dart';
import 'package:loyalty_shop/state/auth_state.dart';
import 'package:loyalty_shop/state/settings_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ยังไม่ login → ไปหน้าเข้าสู่ระบบ', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await SettingsState.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthState()..init()),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: const LoyaltyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('เข้าสู่ระบบ'), findsWidgets);
  });
}
