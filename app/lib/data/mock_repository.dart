import '../models/admin_stats.dart';
import '../models/app_notification.dart';
import '../models/loyalty_card.dart';
import '../models/member.dart';
import '../models/point_transaction.dart';
import '../models/product.dart';
import '../models/program.dart';
import '../models/results.dart';
import '../models/shop.dart';
import 'app_exception.dart';
import 'loyalty_repository.dart';

/// ข้อมูลจำลองในหน่วยความจำ (บท 3–4) – ทุกเมธอดหน่วงเวลาเหมือนเรียก server จริง
/// บัญชีทดลอง: admin@mobile.antcv.org / seller@mobile.antcv.org / mobileinfo@cpe.ict.up.ac.th (รหัสอะไรก็ได้ ≥ 6 ตัว)
class MockRepository implements LoyaltyRepository {
  MockRepository() {
    _seed();
  }

  static const _delay = Duration(milliseconds: 350);
  Future<void> _wait() => Future.delayed(_delay);

  final List<Member> _users = [];
  final List<Shop> _shops = [];
  final List<Product> _products = [];
  final List<Program> _programs = [];
  final Map<int, Map<int, int>> _points = {}; // userId → programId → points
  final List<_Tx> _txs = [];
  final List<AppNotification> _notifications = [];
  Member? _current;
  int _nextId = 1000;

  Member get _me => _current ?? _users.firstWhere((u) => u.role == Role.customer);

  void _seed() {
    _users.addAll(const [
      Member(id: 1, name: 'ผู้ดูแลระบบ', email: 'admin@mobile.antcv.org', role: Role.admin, memberCode: 'MADMIN01'),
      Member(id: 2, name: 'ลุงหมี หมาล่า', email: 'seller@mobile.antcv.org', role: Role.seller, memberCode: 'MSELLER2', phone: '0812345678'),
      Member(id: 3, name: 'Wattanapong', email: 'mobileinfo@cpe.ict.up.ac.th', role: Role.customer, memberCode: 'M7WX9MRX'),
      Member(id: 4, name: 'พี่ฝน ชานม', email: 'fon@example.com', role: Role.seller, memberCode: 'MFON0004'),
      Member(id: 5, name: 'สมหญิง ใจดี', email: 'somying@example.com', role: Role.customer, memberCode: 'MSOMY005'),
      Member(id: 6, name: 'ก้อง นักศึกษา', email: 'kong@example.com', role: Role.customer, memberCode: 'MKONG006'),
    ]);
    _shops.addAll(const [
      Shop(id: 1, ownerId: 2, ownerName: 'ลุงหมี หมาล่า', name: 'หมาล่าย่างลุงหมี', category: 'อาหาร',
          description: 'หมาล่าย่างเตาถ่าน ไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้', phone: '054-466-666',
          address: 'หน้ามหาวิทยาลัยพะเยา', lat: 19.0292, lng: 99.8936),
      Shop(id: 2, ownerId: 4, ownerName: 'พี่ฝน ชานม', name: 'ชานมไข่มุกพี่ฝน', category: 'เครื่องดื่ม',
          description: 'ชานมไข่มุกสดใหม่ทุกวัน แก้วละ 35 บาท', address: 'ตลาดหน้ามอ ล็อก 12'),
      Shop(id: 3, ownerId: 2, ownerName: 'ลุงหมี หมาล่า', name: 'ข้าวมันไก่เจ๊หน่อย', category: 'อาหาร',
          description: 'ข้าวมันไก่ต้ม/ทอด จานละ 45 บาท', address: 'ซอยประตูชัย'),
      Shop(id: 4, ownerId: 4, ownerName: 'พี่ฝน ชานม', name: 'บิงซูหน้ามอ', category: 'ของหวาน',
          description: 'บิงซูนมสด ท็อปปิ้งเต็มถ้วย'),
      Shop(id: 5, ownerId: 6, ownerName: 'ก้อง นักศึกษา', name: 'ซักอบรีดหอใน', category: 'บริการ',
          description: 'ซัก-อบ กิโลละ 30 บาท', status: ShopStatus.pending),
    ]);
    _products.addAll(const [
      Product(id: 1, shopId: 1, name: 'หมาล่าหมู', price: 5, unitLabel: 'ไม้'),
      Product(id: 2, shopId: 1, name: 'หมาล่าไก่', price: 5, unitLabel: 'ไม้'),
      Product(id: 3, shopId: 1, name: 'หมาล่าเห็ดเข็มทอง', price: 10, unitLabel: 'ไม้'),
      Product(id: 4, shopId: 1, name: 'ชาไทยเย็น', price: 25, unitLabel: 'แก้ว'),
      Product(id: 5, shopId: 2, name: 'ชานมไข่มุก', price: 35, unitLabel: 'แก้ว'),
      Product(id: 6, shopId: 2, name: 'ชาเขียวนม', price: 40, unitLabel: 'แก้ว'),
      Product(id: 7, shopId: 3, name: 'ข้าวมันไก่ต้ม', price: 45, unitLabel: 'จาน'),
      Product(id: 8, shopId: 4, name: 'บิงซูนมสด', price: 89, unitLabel: 'ถ้วย'),
    ]);
    _programs.addAll(const [
      Program(id: 1, shopId: 1, name: 'ซื้อครบ 20 ไม้ แถม 1 ไม้', unitLabel: 'ไม้',
          pointsRequired: 20, rewardName: 'หมาล่าหมู 1 ไม้', productId: 1),
      Program(id: 2, shopId: 1, name: 'ทุก 50 บาท = 1 แต้ม', earnMode: EarnMode.amount, amountPerPoint: 50,
          pointsRequired: 10, rewardName: 'ชาไทยเย็น 1 แก้ว', productId: 4),
      Program(id: 3, shopId: 2, name: 'สะสม 10 แก้ว ฟรี 1 แก้ว', unitLabel: 'แก้ว',
          pointsRequired: 10, rewardName: 'ชานมไข่มุก 1 แก้ว', productId: 5),
      Program(id: 4, shopId: 3, name: 'กิน 8 จาน ฟรี 1 จาน', unitLabel: 'จาน',
          pointsRequired: 8, rewardName: 'ข้าวมันไก่ 1 จาน'),
      Program(id: 5, shopId: 4, name: 'ทุก 100 บาท = 1 ดาว', earnMode: EarnMode.amount, amountPerPoint: 100,
          unitLabel: 'ดาว', pointsRequired: 5, rewardName: 'ท็อปปิ้งฟรี'),
    ]);
    _points[3] = {1: 17, 2: 4, 3: 10, 4: 3};
    _points[5] = {1: 6, 3: 2};
    _points[6] = {1: 22};
    final now = DateTime.now();
    _txs.addAll([
      _Tx(1, 3, 1, TxType.earn, 12, qty: 12, at: now.subtract(const Duration(days: 6))),
      _Tx(2, 3, 1, TxType.earn, 5, qty: 5, at: now.subtract(const Duration(days: 2))),
      _Tx(3, 3, 2, TxType.earn, 4, amount: 210, at: now.subtract(const Duration(days: 2))),
      _Tx(4, 3, 3, TxType.earn, 10, qty: 10, at: now.subtract(const Duration(days: 1))),
      _Tx(5, 3, 4, TxType.earn, 3, qty: 3, at: now.subtract(const Duration(hours: 5))),
      _Tx(6, 5, 1, TxType.earn, 6, qty: 6, at: now.subtract(const Duration(hours: 3))),
      _Tx(7, 6, 1, TxType.earn, 42, qty: 42, at: now.subtract(const Duration(days: 9))),
      _Tx(8, 6, 1, TxType.redeem, -20, note: 'แลก หมาล่าหมู 1 ไม้ x1', at: now.subtract(const Duration(days: 3))),
    ]);
    _notifications.addAll([
      AppNotification(id: 1, title: '🎉 ชานมไข่มุกพี่ฝน: แลกรางวัลได้แล้ว',
          body: 'สะสมครบ 10 แก้ว รับ ชานมไข่มุก 1 แก้ว ได้ 1 สิทธิ์',
          data: const {'type': 'reward_ready', 'membership_id': 3}, createdAt: now.subtract(const Duration(days: 1))),
      AppNotification(id: 2, title: 'หมาล่าย่างลุงหมี: +5 ไม้', body: 'ยอดสะสม 17/20 ไม้',
          data: const {'type': 'earn', 'membership_id': 1}, createdAt: now.subtract(const Duration(days: 2))),
      AppNotification(id: 3, title: 'ประกาศจากระบบ', body: 'ยินดีต้อนรับสู่ Loyalty Shop',
          data: const {'type': 'broadcast'}, readAt: now, createdAt: now.subtract(const Duration(days: 7))),
    ]);
  }

  // ---------- helpers ----------
  Shop _shop(int id) => _shops.firstWhere((s) => s.id == id, orElse: () => throw const AppException('ไม่พบร้านค้า', statusCode: 404));
  Program _program(int id) => _programs.firstWhere((p) => p.id == id, orElse: () => throw const AppException('ไม่พบกติกา', statusCode: 404));

  // card id = userId * 100 + programId (ข้อมูลจำลองเท่านั้น)
  LoyaltyCard _card(int userId, int programId) {
    final p = _program(programId);
    final s = _shop(p.shopId);
    final txs = _txs.where((t) => t.userId == userId && t.programId == programId);
    return LoyaltyCard(
      id: userId * 100 + programId,
      points: _points[userId]?[programId] ?? 0,
      totalEarned: txs.where((t) => t.points > 0).fold(0, (a, t) => a + t.points),
      totalRedeemed: txs.where((t) => t.points < 0).fold(0, (a, t) => a - t.points),
      updatedAt: txs.isEmpty ? DateTime.now() : txs.map((t) => t.at).reduce((a, b) => a.isAfter(b) ? a : b),
      program: p,
      shopId: s.id,
      shopName: s.name,
      shopCategory: s.category,
      shopImageUrl: s.imageUrl,
    );
  }

  PointTransaction _toPt(_Tx t) {
    final u = _users.firstWhere((u) => u.id == t.userId);
    final p = _program(t.programId);
    return PointTransaction(
      id: t.id,
      type: t.type,
      points: t.points,
      qty: t.qty?.toDouble(),
      amount: t.amount,
      note: t.note,
      createdAt: t.at,
      customerName: u.name,
      memberCode: u.memberCode,
      programName: p.name,
      unitLabel: p.unitLabel,
    );
  }

  // ---------- Auth ----------
  @override
  Future<Member?> restoreSession() async => _current; // ข้อมูลจำลองไม่จำการ login ข้ามการเปิดแอป

  @override
  Future<Member> login(String email, String pass) async {
    await _wait();
    final user = _users.where((u) => u.email == email.trim().toLowerCase()).firstOrNull;
    if (user == null || pass.length < 6) {
      throw const AppException('อีเมลหรือรหัสผ่านไม่ถูกต้อง', statusCode: 401);
    }
    return _current = user;
  }

  @override
  Future<Member> register({required String name, required String email, required String pass}) async {
    await _wait();
    if (_users.any((u) => u.email == email.trim().toLowerCase())) {
      throw const AppException('อีเมลนี้ถูกใช้สมัครแล้ว', statusCode: 409);
    }
    final m = Member(id: _nextId++, name: name, email: email.trim().toLowerCase(), memberCode: 'MNEW${_nextId % 10000}');
    _users.add(m);
    return _current = m;
  }

  @override
  Future<String> forgotPassword(String email) async {
    await _wait();
    return 'ถ้ามีบัญชีนี้ในระบบ เราได้ส่งรหัส 6 หลักไปที่อีเมลแล้ว (ข้อมูลจำลอง: ใช้รหัส 123456)';
  }

  @override
  Future<void> resetPassword({required String email, required String code, required String pass}) async {
    await _wait();
    if (code != '123456') throw const AppException('รหัสไม่ถูกต้องหรือหมดอายุแล้ว', statusCode: 400);
  }

  @override
  Future<Member> me() async {
    await _wait();
    return _me;
  }

  @override
  Future<Member> updateProfile({String? name, String? phone}) async {
    await _wait();
    final updated = _me.copyWith(name: name, phone: phone);
    _users[_users.indexWhere((u) => u.id == updated.id)] = updated;
    return _current = updated;
  }

  @override
  Future<void> changePassword(String oldPass, String newPass) async {
    await _wait();
    if (oldPass.length < 6) throw const AppException('รหัสผ่านเดิมไม่ถูกต้อง');
  }

  @override
  Future<void> deleteAccount(String pass) async {
    await _wait();
    _users.removeWhere((u) => u.id == _me.id);
    _current = null;
  }

  @override
  Future<void> logout() async {
    _current = null;
  }

  @override
  Future<void> registerDevice(String token) async {}

  @override
  Future<void> unregisterDevice(String token) async {}

  // ---------- Customer ----------
  @override
  Future<List<Shop>> getShops({String? query, String? category}) async {
    await _wait();
    final q = query?.trim().toLowerCase() ?? '';
    return [
      for (final s in _shops)
        if (s.status == ShopStatus.approved &&
            (category == null || s.category == category) &&
            (q.isEmpty || s.name.toLowerCase().contains(q) || s.description.toLowerCase().contains(q)))
          Shop(
            id: s.id, ownerId: s.ownerId, name: s.name, description: s.description, category: s.category,
            phone: s.phone, address: s.address, lat: s.lat, lng: s.lng, status: s.status,
            programs: _programs.where((p) => p.shopId == s.id && p.isActive).toList(),
          ),
    ];
  }

  @override
  Future<ShopDetail> getShop(int id) async {
    await _wait();
    return ShopDetail(
      shop: _shop(id),
      products: _products.where((p) => p.shopId == id).toList(),
      programs: _programs.where((p) => p.shopId == id).toList(),
    );
  }

  @override
  Future<List<LoyaltyCard>> getMyCards() async {
    await _wait();
    final cards = [for (final pid in (_points[_me.id] ?? {}).keys) _card(_me.id, pid)];
    cards.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return cards;
  }

  @override
  Future<CardDetail> getCard(int id) async {
    await _wait();
    final programId = id % 100;
    return CardDetail(
      card: _card(_me.id, programId),
      transactions: _txs.where((t) => t.userId == _me.id && t.programId == programId).map(_toPt).toList().reversed.toList(),
    );
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    await _wait();
    return List.of(_notifications)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> markNotificationRead(int id) async {
    final i = _notifications.indexWhere((n) => n.id == id);
    if (i >= 0) _notifications[i] = _notifications[i].markRead();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].markRead();
    }
  }

  @override
  Future<Shop> openShop(Shop draft) async {
    await _wait();
    final shop = Shop(
      id: _nextId++, ownerId: _me.id, ownerName: _me.name, name: draft.name, description: draft.description,
      category: draft.category, phone: draft.phone, address: draft.address, status: ShopStatus.pending,
    );
    _shops.add(shop);
    return shop;
  }

  // ---------- Seller ----------
  @override
  Future<List<Shop>> getMyShops() async {
    await _wait();
    // ข้อมูลจำลอง: ผู้ขายตัวอย่าง (id 2) มี 2 ร้าน
    final ownerId = _me.role == Role.customer ? _me.id : (_me.role == Role.admin ? 2 : _me.id);
    return _shops.where((s) => s.ownerId == ownerId).toList();
  }

  @override
  Future<Shop> updateShop(int id, Shop draft) async {
    await _wait();
    final old = _shop(id);
    final updated = Shop(
      id: id, ownerId: old.ownerId, ownerName: old.ownerName, name: draft.name, description: draft.description,
      category: draft.category, phone: draft.phone, address: draft.address, lat: old.lat, lng: old.lng,
      status: old.status,
    );
    _shops[_shops.indexWhere((s) => s.id == id)] = updated;
    return updated;
  }

  @override
  Future<void> deleteShop(int id) async {
    await _wait();
    _shops.removeWhere((s) => s.id == id);
  }

  @override
  Future<Product> saveProduct(int shopId, Product product) async {
    await _wait();
    final p = Product(
      id: product.id == 0 ? _nextId++ : product.id, shopId: shopId, name: product.name,
      price: product.price, unitLabel: product.unitLabel, isActive: product.isActive,
    );
    final i = _products.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      _products[i] = p;
    } else {
      _products.add(p);
    }
    return p;
  }

  @override
  Future<void> deleteProduct(int id) async {
    await _wait();
    _products.removeWhere((p) => p.id == id);
  }

  @override
  Future<Program> saveProgram(int shopId, Program program) async {
    await _wait();
    final p = Program(
      id: program.id == 0 ? _nextId++ : program.id, shopId: shopId, name: program.name,
      earnMode: program.earnMode, unitLabel: program.unitLabel, amountPerPoint: program.amountPerPoint,
      pointsRequired: program.pointsRequired, rewardName: program.rewardName, productId: program.productId,
      isActive: program.isActive,
    );
    final i = _programs.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      _programs[i] = p;
    } else {
      _programs.add(p);
    }
    return p;
  }

  @override
  Future<void> deleteProgram(int id) async {
    await _wait();
    _programs.removeWhere((p) => p.id == id);
  }

  Member _customerByCode(String code) => _users.firstWhere(
        (u) => u.memberCode == code.trim().toUpperCase(),
        orElse: () => throw const AppException('ไม่พบสมาชิกจากรหัสนี้', statusCode: 404),
      );

  @override
  Future<MemberLookup> lookupMember(int shopId, String memberCode) async {
    await _wait();
    final c = _customerByCode(memberCode);
    return MemberLookup(
      customerId: c.id,
      customerName: c.name,
      memberCode: c.memberCode,
      balances: [
        for (final p in _programs.where((p) => p.shopId == shopId && p.isActive))
          ProgramBalance(program: p, points: _points[c.id]?[p.id] ?? 0),
      ],
    );
  }

  @override
  Future<PointResult> earn(int shopId,
      {required String memberCode, required int programId, int? qty, double? amount, String? note}) async {
    await _wait();
    final c = _customerByCode(memberCode);
    final p = _program(programId);
    final pts = p.pointsFor(qty: qty, amount: amount);
    if (pts <= 0) throw const AppException('จำนวน/ยอดเงินยังไม่ได้แต้ม');
    final total = (_points[c.id]?[p.id] ?? 0) + pts;
    (_points[c.id] ??= {})[p.id] = total;
    _txs.add(_Tx(_nextId++, c.id, p.id, TxType.earn, pts, qty: qty, amount: amount, note: note, at: DateTime.now()));
    return PointResult(message: 'เพิ่ม $pts ${p.unitLabel} ให้ ${c.name} แล้ว', points: total, rewardsAvailable: p.rewardsFor(total));
  }

  @override
  Future<PointResult> redeem(int shopId, {required String memberCode, required int programId, int rewards = 1}) async {
    await _wait();
    final c = _customerByCode(memberCode);
    final p = _program(programId);
    final cost = rewards * p.pointsRequired;
    final have = _points[c.id]?[p.id] ?? 0;
    if (have < cost) throw AppException('แต้มไม่พอ ต้องใช้ $cost ${p.unitLabel}');
    _points[c.id]![p.id] = have - cost;
    _txs.add(_Tx(_nextId++, c.id, p.id, TxType.redeem, -cost, note: 'แลก ${p.rewardName} x$rewards', at: DateTime.now()));
    return PointResult(message: 'แลก ${p.rewardName} x$rewards ให้ ${c.name} แล้ว', points: have - cost, rewardsAvailable: p.rewardsFor(have - cost));
  }

  @override
  Future<List<PointTransaction>> getShopTransactions(int shopId) async {
    await _wait();
    final ids = _programs.where((p) => p.shopId == shopId).map((p) => p.id).toSet();
    final list = _txs.where((t) => ids.contains(t.programId)).map(_toPt).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<ShopCustomer>> getShopCustomers(int shopId) async {
    await _wait();
    return [
      for (final entry in _points.entries)
        for (final pe in entry.value.entries)
          if (_program(pe.key).shopId == shopId)
            ShopCustomer(
              userId: entry.key,
              name: _users.firstWhere((u) => u.id == entry.key).name,
              memberCode: _users.firstWhere((u) => u.id == entry.key).memberCode,
              programName: _program(pe.key).name,
              unitLabel: _program(pe.key).unitLabel,
              pointsRequired: _program(pe.key).pointsRequired,
              points: pe.value,
              updatedAt: _card(entry.key, pe.key).updatedAt,
            ),
    ];
  }

  // ---------- Admin ----------
  @override
  Future<AdminStats> getAdminStats() async {
    await _wait();
    return AdminStats(
      users: _users.length,
      sellers: _users.where((u) => u.role == Role.seller).length,
      customers: _users.where((u) => u.role == Role.customer).length,
      shopsApproved: _shops.where((s) => s.status == ShopStatus.approved).length,
      shopsPending: _shops.where((s) => s.status == ShopStatus.pending).length,
      cards: _points.values.fold(0, (a, m) => a + m.length),
      tx7d: _txs.where((t) => DateTime.now().difference(t.at).inDays < 7).length,
      pointsEarned: _txs.where((t) => t.points > 0).fold(0, (a, t) => a + t.points),
      pointsRedeemed: _txs.where((t) => t.points < 0).fold(0, (a, t) => a - t.points),
    );
  }

  @override
  Future<List<Shop>> getAdminShops({ShopStatus? status}) async {
    await _wait();
    return _shops.where((s) => status == null || s.status == status).toList();
  }

  @override
  Future<Shop> setShopStatus(int id, ShopStatus status) async {
    await _wait();
    final s = _shop(id);
    final updated = Shop(
      id: s.id, ownerId: s.ownerId, ownerName: s.ownerName, name: s.name, description: s.description,
      category: s.category, phone: s.phone, address: s.address, status: status,
    );
    _shops[_shops.indexWhere((x) => x.id == id)] = updated;
    if (status == ShopStatus.approved) {
      final i = _users.indexWhere((u) => u.id == s.ownerId && u.role == Role.customer);
      if (i >= 0) _users[i] = _users[i].copyWith(role: Role.seller);
    }
    return updated;
  }

  @override
  Future<List<Member>> getUsers({String? query, Role? role}) async {
    await _wait();
    final q = query?.trim().toLowerCase() ?? '';
    return _users
        .where((u) => (role == null || u.role == role) &&
            (q.isEmpty || u.name.toLowerCase().contains(q) || u.email.contains(q) || u.memberCode.toLowerCase().contains(q)))
        .toList();
  }

  @override
  Future<Member> updateUser(int id, {Role? role, bool? isActive}) async {
    await _wait();
    final i = _users.indexWhere((u) => u.id == id);
    if (i < 0) throw const AppException('ไม่พบผู้ใช้', statusCode: 404);
    return _users[i] = _users[i].copyWith(role: role, isActive: isActive);
  }

  @override
  Future<void> broadcast({required String title, required String body, Role? role}) async {
    await _wait();
    _notifications.add(AppNotification(id: _nextId++, title: title, body: body, data: const {'type': 'broadcast'}, createdAt: DateTime.now()));
  }
}

class _Tx {
  final int id, userId, programId, points;
  final TxType type;
  final int? qty;
  final double? amount;
  final String? note;
  final DateTime at;
  _Tx(this.id, this.userId, this.programId, this.type, this.points, {this.qty, this.amount, this.note, required this.at});
}
