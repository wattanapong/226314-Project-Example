import 'package:flutter/foundation.dart';

import '../data/loyalty_repository.dart';
import '../models/member.dart';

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

  /// เรียกครั้งเดียวตอนเปิดแอป: ตรวจว่าเคย login ค้างไว้หรือไม่
  /// บท 4: ข้อมูลจำลองยังไม่จำการ login · บท 5: อ่าน token จาก secure storage
  Future<void> init() async {
    await Future.delayed(const Duration(milliseconds: 800)); // ให้เห็นหน้า Splash
    _initializing = false;
    notifyListeners();
  }

  Future<void> login(String email, String pass) async {
    _user = await Repo.instance.login(email, pass);
    notifyListeners();
  }

  Future<void> register({required String name, required String email, required String pass}) async {
    _user = await Repo.instance.register(name: name, email: email, pass: pass);
    notifyListeners();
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
