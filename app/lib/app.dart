import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'router.dart';
import 'state/auth_state.dart';
import 'state/settings_state.dart';
import 'theme.dart';

class LoyaltyApp extends StatefulWidget {
  const LoyaltyApp({super.key});

  @override
  State<LoyaltyApp> createState() => _LoyaltyAppState();
}

class _LoyaltyAppState extends State<LoyaltyApp> {
  late final GoRouter _router = createRouter(context.read<AuthState>()); // สร้างครั้งเดียว

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Loyalty Shop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: context.watch<SettingsState>().themeMode, // บท 6: จำธีมที่ผู้ใช้เลือก
      routerConfig: _router,
    );
  }
}
