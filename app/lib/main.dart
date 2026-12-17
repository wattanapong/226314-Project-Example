import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config.dart';
import 'data/api_repository.dart';
import 'data/loyalty_repository.dart';
import 'services/api_client.dart';
import 'state/auth_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthState();

  // บท 5: สลับจากข้อมูลจำลองเป็น API จริง (หน้าจอทุกหน้าไม่ต้องแก้ เพราะเรียกผ่าน Repo.instance)
  if (!useMock) {
    Repo.instance = ApiRepository(ApiClient(onUnauthorized: auth.sessionExpired));
  }

  runApp(
    ChangeNotifierProvider.value(
      value: auth..init(),
      child: const LoyaltyApp(),
    ),
  );
}
