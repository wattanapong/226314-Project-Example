import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config.dart';
import 'data/api_repository.dart';
import 'data/loyalty_repository.dart';
import 'services/api_client.dart';
import 'state/auth_state.dart';
import 'state/settings_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // ต้องมีก่อนเรียก plugin (shared_preferences ฯลฯ)
  final auth = AuthState();
  final settings = await SettingsState.load(); // อ่านค่าตั้งค่าก่อนวาดหน้าแรก (ธีมไม่กระพริบ)

  // บท 5: สลับจากข้อมูลจำลองเป็น API จริง (หน้าจอทุกหน้าไม่ต้องแก้ เพราะเรียกผ่าน Repo.instance)
  if (!useMock) {
    Repo.instance = ApiRepository(ApiClient(onUnauthorized: auth.sessionExpired));
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth..init()),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: const LoyaltyApp(),
    ),
  );
}
