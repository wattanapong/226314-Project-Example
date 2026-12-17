import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'models/member.dart';
import 'router.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';
import 'state/auth_state.dart';
import 'state/settings_state.dart';
import 'theme.dart';

class LoyaltyApp extends StatefulWidget {
  const LoyaltyApp({super.key});

  @override
  State<LoyaltyApp> createState() => _LoyaltyAppState();
}

class _LoyaltyAppState extends State<LoyaltyApp> {
  late final AuthState _auth = context.read<AuthState>();
  late final GoRouter _router = createRouter(_auth); // สร้างครั้งเดียว
  String? _pendingRoute;

  @override
  void initState() {
    super.initState();
    // บท 7: แตะแจ้งเตือน (local หรือ push) → เปิดหน้าที่เกี่ยวข้อง
    NotificationService.instance.onTap = _openRoute;
    PushService.instance.onOpen = _openRoute;
    _auth.addListener(_flush);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final route = PushService.instance.pendingRoute ?? await NotificationService.instance.launchRoute();
      if (route != null) _openRoute(route);
    });
  }

  @override
  void dispose() {
    _auth.removeListener(_flush);
    super.dispose();
  }

  void _openRoute(String route) {
    _pendingRoute = route;
    _flush();
  }

  /// เปิดหน้าเมื่อพร้อม (แอปเพิ่งเปิดอาจยังตรวจ login ไม่เสร็จ)
  void _flush() {
    final route = _pendingRoute;
    if (route == null || _auth.initializing || !_auth.isLoggedIn) return;
    _pendingRoute = null;
    final role = _auth.role;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (route) {
        case 'inbox':
          _router.go(switch (role) { Role.seller => '/seller/notifications', Role.admin => '/admin', _ => '/notifications' });
        case 'cards':
          _router.go(role == Role.seller ? '/seller/cards' : '/cards');
        default:
          _router.push(route);
      }
    });
  }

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
