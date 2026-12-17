import 'package:flutter/foundation.dart';

import '../data/loyalty_repository.dart';
import '../models/member.dart';
import '../services/push_service.dart';

/// สถานะการเข้าสู่ระบบของทั้งแอป (ChangeNotifier + Provider)
/// - หน้าจอใช้ context.watch<AuthState>() เพื่อ rebuild เมื่อผู้ใช้เปลี่ยน
/// - GoRouter ใช้เป็น refreshListenable เพื่อ redirect อัตโนมัติเมื่อ login/logout
class AuthState extends ChangeNotifier {
  Member? _user;
  bool _initializing = true;

  Member? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get initializing => _initializing;
  Role? get role => _user?.role;

  /// เรียกครั้งเดียวตอนเปิดแอป: มี token ที่ยังใช้ได้ → เข้าแอปได้เลยไม่ต้อง login
  Future<void> init() async {
    try {
      _user = await Repo.instance.restoreSession();
      if (_user != null) PushService.instance.registerDevice(); // บท 7 (ไม่ต้องรอ)
    } catch (e) {
      debugPrint('restore session failed: $e'); // ไม่มีเน็ต/ token หมดอายุ → ไปหน้า Login
      _user = null;
    }
    _initializing = false;
    notifyListeners();
  }

  /// ApiClient เรียกเมื่อ server ตอบ 401 ระหว่างใช้งาน (token หมดอายุ)
  void sessionExpired() {
    if (_user == null) return; // เช่น login ผิด ไม่ต้องทำอะไร
    _user = null;
    notifyListeners();
  }

  Future<void> login(String email, String pass) async {
    _user = await Repo.instance.login(email, pass);
    notifyListeners();
    PushService.instance.registerDevice();
  }

  Future<void> register({required String name, required String email, required String pass}) async {
    _user = await Repo.instance.register(name: name, email: email, pass: pass);
    notifyListeners();
    PushService.instance.registerDevice();
  }

  /// โหลดข้อมูลผู้ใช้ใหม่ (เช่น admin อนุมัติร้านแล้ว role เปลี่ยนเป็น seller)
  Future<void> refresh() async {
    if (_user == null) return;
    _user = await Repo.instance.me();
    notifyListeners();
  }

  void updateUser(Member member) {
    _user = member;
    notifyListeners();
  }

  Future<void> logout() async {
    await PushService.instance.unregisterDevice(); // ต้องทำก่อนลบ token ของ API
    await Repo.instance.logout();
    _user = null;
    notifyListeners();
  }

  Future<void> deleteAccount(String pass) async {
    await Repo.instance.deleteAccount(pass);
    _user = null;
    notifyListeners();
  }
}
