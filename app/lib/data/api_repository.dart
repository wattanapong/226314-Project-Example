import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/admin_stats.dart';
import '../models/app_notification.dart';
import '../models/loyalty_card.dart';
import '../models/member.dart';
import '../models/point_transaction.dart';
import '../models/product.dart';
import '../models/program.dart';
import '../models/results.dart';
import '../models/shop.dart';
import '../services/api_client.dart';
import 'app_exception.dart';
import 'local_db.dart';
import 'loyalty_repository.dart';

/// แหล่งข้อมูลจริง: REST API ของ mobile.antcv.org (สเปกเต็มดู server/API.md)
class ApiRepository implements LoyaltyRepository {
  ApiRepository(this.api);
  final ApiClient api;

  /// แปลง list ใน JSON เป็น model
  List<T> _list<T>(Map<String, dynamic> json, String key, T Function(Map<String, dynamic>) fromJson) =>
      [for (final e in (json[key] as List<dynamic>? ?? const [])) fromJson(e as Map<String, dynamic>)];

  Map<String, dynamic> _map(Map<String, dynamic> json, String key) => json[key] as Map<String, dynamic>;

  // ---------- Auth ----------
  /// บท 6: จำข้อมูลผู้ใช้ล่าสุดไว้ใน shared_preferences → เปิดแอปตอนไม่มีเน็ตก็ยังเข้าได้
  static const _lastMemberKey = 'last_member';

  Future<Member> _rememberMember(Member m) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastMemberKey, jsonEncode(m.toJson()));
    return m;
  }

  @override
  Future<Member?> restoreSession() async {
    if (await api.tokens.read() == null) return null;
    try {
      return await me();
    } on AppException catch (e) {
      if (e.isUnauthorized) {
        await api.tokens.delete(); // token หมดอายุ
        rethrow;
      }
      if (e.statusCode != null) rethrow;
      // ออฟไลน์: ใช้ข้อมูลผู้ใช้ล่าสุดที่จำไว้
      final saved = (await SharedPreferences.getInstance()).getString(_lastMemberKey);
      if (saved == null) rethrow;
      return Member.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    }
  }

  Future<Member> _saveSession(Map<String, dynamic> res) async {
    await api.tokens.write(res['token'] as String);
    return _rememberMember(Member.fromJson(_map(res, 'member')));
  }

  Future<void> _clearLocal() async {
    await api.tokens.delete();
    await (await SharedPreferences.getInstance()).remove(_lastMemberKey);
    await LocalDb.instance.clearAll(); // ไม่ทิ้งข้อมูลส่วนตัวไว้ในเครื่อง
  }

  @override
  Future<Member> login(String email, String pass) async =>
      _saveSession(await api.post('/api/auth/login', {'email': email, 'pass': pass}));

  @override
  Future<Member> register({required String name, required String email, required String pass}) async =>
      _saveSession(await api.post('/api/auth/register', {'name': name, 'email': email, 'pass': pass}));

  @override
  Future<String> forgotPassword(String email) async {
    final res = await api.post('/api/auth/forgot', {'email': email});
    final dev = res['dev_code']; // มีเฉพาะ server โหมดพัฒนาที่ยังไม่ตั้ง SMTP
    return dev == null ? res['message'] as String : '${res['message']}\n(โหมดพัฒนา: รหัสคือ $dev)';
  }

  @override
  Future<void> resetPassword({required String email, required String code, required String pass}) =>
      api.post('/api/auth/reset', {'email': email, 'code': code, 'pass': pass});

  @override
  Future<Member> me() async => _rememberMember(Member.fromJson(_map(await api.get('/api/auth/me'), 'member')));

  @override
  Future<Member> updateProfile({String? name, String? phone}) async =>
      Member.fromJson(_map(await api.put('/api/auth/me', {'name': name, 'phone': phone}), 'member'));

  @override
  Future<void> changePassword(String oldPass, String newPass) =>
      api.put('/api/auth/password', {'old_pass': oldPass, 'new_pass': newPass});

  @override
  Future<void> deleteAccount(String pass) async {
    await api.delete('/api/auth/me', {'pass': pass});
    await _clearLocal();
  }

  @override
  Future<void> logout() => _clearLocal();

  @override
  Future<void> registerDevice(String token) => api.post('/api/me/devices', {'token': token, 'platform': 'android'});

  @override
  Future<void> unregisterDevice(String token) => api.delete('/api/me/devices', {'token': token});

  // ---------- Customer ----------
  @override
  Future<List<Shop>> getShops({String? query, String? category}) async =>
      _list(await api.get('/api/shops', query: {'q': query, 'category': category}), 'shops', Shop.fromJson);

  @override
  Future<ShopDetail> getShop(int id) async {
    final res = await api.get('/api/shops/$id');
    return ShopDetail(
      shop: Shop.fromJson(_map(res, 'shop')),
      products: _list(res, 'products', Product.fromJson),
      programs: _list(res, 'programs', Program.fromJson),
    );
  }

  @override
  Future<List<LoyaltyCard>> getMyCards() async {
    try {
      final cards = _list(await api.get('/api/me/cards'), 'cards', LoyaltyCard.fromJson);
      await LocalDb.instance.saveCards(cards); // เก็บสำเนาไว้ใช้ตอนออฟไลน์
      return cards;
    } on AppException catch (e) {
      if (e.statusCode != null) rethrow; // server ตอบ error จริง ไม่ใช่ปัญหาเน็ต
      final cached = await LocalDb.instance.getCachedCards();
      if (cached.isEmpty) rethrow;
      return cached;
    }
  }

  @override
  Future<CardDetail> getCard(int id) async {
    try {
      final res = await api.get('/api/me/cards/$id');
      return CardDetail(
        card: LoyaltyCard.fromJson(_map(res, 'card')),
        transactions: _list(res, 'transactions', PointTransaction.fromJson),
      );
    } on AppException catch (e) {
      if (e.statusCode != null) rethrow;
      final cached = (await LocalDb.instance.getCachedCards()).where((c) => c.id == id);
      if (cached.isEmpty) rethrow;
      return CardDetail(card: cached.first); // ออฟไลน์: ไม่มีประวัติ แต่เห็นแต้มล่าสุด
    }
  }

  @override
  Future<List<AppNotification>> getNotifications() async =>
      _list(await api.get('/api/me/notifications'), 'notifications', AppNotification.fromJson);

  @override
  Future<void> markNotificationRead(int id) => api.put('/api/me/notifications/$id/read');

  @override
  Future<void> markAllNotificationsRead() => api.put('/api/me/notifications/read-all');

  @override
  Future<Shop> openShop(Shop draft) async => Shop.fromJson(_map(await api.post('/api/shops', draft.toJson()), 'shop'));

  // ---------- Seller ----------
  @override
  Future<List<Shop>> getMyShops() async => _list(await api.get('/api/me/shops'), 'shops', Shop.fromJson);

  @override
  Future<Shop> updateShop(int id, Shop draft) async =>
      Shop.fromJson(_map(await api.put('/api/shops/$id', draft.toJson()), 'shop'));

  @override
  Future<void> deleteShop(int id) => api.delete('/api/shops/$id');

  @override
  Future<Product> saveProduct(int shopId, Product product) async {
    final res = product.id == 0
        ? await api.post('/api/shops/$shopId/products', product.toJson())
        : await api.put('/api/products/${product.id}', product.toJson());
    return Product.fromJson(_map(res, 'product'));
  }

  @override
  Future<void> deleteProduct(int id) => api.delete('/api/products/$id');

  @override
  Future<Program> saveProgram(int shopId, Program program) async {
    final res = program.id == 0
        ? await api.post('/api/shops/$shopId/programs', program.toJson())
        : await api.put('/api/programs/${program.id}', program.toJson());
    return Program.fromJson(_map(res, 'program'));
  }

  @override
  Future<void> deleteProgram(int id) => api.delete('/api/programs/$id');

  @override
  Future<MemberLookup> lookupMember(int shopId, String memberCode) async =>
      MemberLookup.fromJson(await api.get('/api/shops/$shopId/members/${Uri.encodeComponent(memberCode)}'));

  @override
  Future<PointResult> earn(int shopId,
          {required String memberCode, required int programId, int? qty, double? amount, String? note}) async =>
      PointResult.fromJson(await api.post('/api/shops/$shopId/earn', {
        'member_code': memberCode,
        'program_id': programId,
        'qty': qty,
        'amount': amount,
        'note': note,
      }));

  @override
  Future<PointResult> redeem(int shopId, {required String memberCode, required int programId, int rewards = 1}) async =>
      PointResult.fromJson(await api.post('/api/shops/$shopId/redeem', {
        'member_code': memberCode,
        'program_id': programId,
        'rewards': rewards,
      }));

  @override
  Future<List<PointTransaction>> getShopTransactions(int shopId) async =>
      _list(await api.get('/api/shops/$shopId/transactions'), 'transactions', PointTransaction.fromJson);

  @override
  Future<List<ShopCustomer>> getShopCustomers(int shopId) async =>
      _list(await api.get('/api/shops/$shopId/customers'), 'customers', ShopCustomer.fromJson);

  // ---------- Admin ----------
  @override
  Future<AdminStats> getAdminStats() async => AdminStats.fromJson(_map(await api.get('/api/admin/stats'), 'stats'));

  @override
  Future<List<Shop>> getAdminShops({ShopStatus? status}) async =>
      _list(await api.get('/api/admin/shops', query: {'status': status?.name}), 'shops', Shop.fromJson);

  @override
  Future<Shop> setShopStatus(int id, ShopStatus status) async =>
      Shop.fromJson(_map(await api.put('/api/admin/shops/$id/status', {'status': status.name}), 'shop'));

  @override
  Future<List<Member>> getUsers({String? query, Role? role}) async =>
      _list(await api.get('/api/admin/users', query: {'q': query, 'role': role?.name}), 'users', Member.fromJson);

  @override
  Future<Member> updateUser(int id, {Role? role, bool? isActive}) async =>
      Member.fromJson(_map(await api.put('/api/admin/users/$id', {'role': role?.name, 'is_active': isActive}), 'user'));

  @override
  Future<void> broadcast({required String title, required String body, Role? role}) =>
      api.post('/api/admin/broadcast', {'title': title, 'body': body, 'role': role?.name});
}
