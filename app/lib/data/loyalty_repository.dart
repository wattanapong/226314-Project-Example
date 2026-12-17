import '../models/admin_stats.dart';
import '../models/app_notification.dart';
import '../models/loyalty_card.dart';
import '../models/member.dart';
import '../models/point_transaction.dart';
import '../models/product.dart';
import '../models/program.dart';
import '../models/results.dart';
import '../models/shop.dart';
import 'mock_repository.dart';

/// สัญญา (interface) ของแหล่งข้อมูลทั้งหมดในแอป
/// - บท 3: MockRepository (ข้อมูลจำลอง)
/// - บท 5: ApiRepository (เรียก https://mobile.antcv.org) – สลับใน main.dart
/// หน้าจอเรียกผ่าน Repo.instance เท่านั้น จึงสลับแหล่งข้อมูลได้โดยไม่แก้หน้าจอ
abstract class LoyaltyRepository {
  // ---------- Auth ----------
  /// เปิดแอปครั้งถัดไป: ถ้ามี token ที่ยังใช้ได้ คืนข้อมูลผู้ใช้ (ไม่ต้อง login ใหม่)
  Future<Member?> restoreSession();
  Future<Member> login(String email, String pass);
  Future<Member> register({required String name, required String email, required String pass});
  /// คืนข้อความจาก server (โหมดพัฒนาอาจมีรหัส dev_code ต่อท้าย)
  Future<String> forgotPassword(String email);
  Future<void> resetPassword({required String email, required String code, required String pass});
  Future<Member> me();
  Future<Member> updateProfile({String? name, String? phone});
  Future<void> changePassword(String oldPass, String newPass);
  Future<void> deleteAccount(String pass);
  Future<void> logout();
  /// บท 7: FID (Firebase Installation ID) ของเครื่องนี้ (server ใช้ส่ง push)
  Future<void> registerDevice(String token);
  Future<void> unregisterDevice(String token);

  // ---------- Customer ----------
  Future<List<Shop>> getShops({String? query, String? category});
  Future<ShopDetail> getShop(int id);
  Future<List<LoyaltyCard>> getMyCards();
  Future<CardDetail> getCard(int id);
  Future<List<AppNotification>> getNotifications();
  Future<void> markNotificationRead(int id);
  Future<void> markAllNotificationsRead();
  Future<Shop> openShop(Shop draft);

  // ---------- Seller ----------
  Future<List<Shop>> getMyShops();
  Future<Shop> updateShop(int id, Shop draft);
  Future<void> deleteShop(int id);
  /// product.id == 0 → สร้างใหม่, อื่น ๆ → แก้ไข
  Future<Product> saveProduct(int shopId, Product product);
  Future<void> deleteProduct(int id);
  Future<Program> saveProgram(int shopId, Program program);
  Future<void> deleteProgram(int id);
  Future<MemberLookup> lookupMember(int shopId, String memberCode);
  Future<PointResult> earn(int shopId,
      {required String memberCode, required int programId, int? qty, double? amount, String? note});
  Future<PointResult> redeem(int shopId,
      {required String memberCode, required int programId, int rewards = 1});
  Future<List<PointTransaction>> getShopTransactions(int shopId);
  Future<List<ShopCustomer>> getShopCustomers(int shopId);

  // ---------- Admin ----------
  Future<AdminStats> getAdminStats();
  Future<List<Shop>> getAdminShops({ShopStatus? status});
  Future<Shop> setShopStatus(int id, ShopStatus status);
  Future<List<Member>> getUsers({String? query, Role? role});
  Future<Member> updateUser(int id, {Role? role, bool? isActive});
  Future<void> broadcast({required String title, required String body, Role? role});
}

/// จุดเดียวที่บอกว่าแอปใช้แหล่งข้อมูลไหน (Service Locator อย่างง่าย)
class Repo {
  static LoyaltyRepository instance = MockRepository();
}
