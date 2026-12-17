import 'package:flutter/material.dart';

import '../../models/member.dart';
import '../account/change_password_page.dart';
import '../account/delete_account_page.dart';
import '../account/edit_profile_page.dart';
import '../account/profile_page.dart';
import '../account/settings_page.dart';
import '../admin/admin_home_page.dart';
import '../admin/broadcast_page.dart';
import '../admin/shop_approvals_page.dart';
import '../admin/user_edit_page.dart';
import '../admin/users_page.dart';
import '../auth/forgot_password_page.dart';
import '../auth/login_page.dart';
import '../auth/register_page.dart';
import '../auth/splash_page.dart';
import '../customer/card_detail_page.dart';
import '../customer/cards_page.dart';
import '../customer/member_qr_page.dart';
import '../customer/notifications_page.dart';
import '../customer/shop_detail_page.dart';
import '../customer/shop_list_page.dart';
import '../seller/grant_page.dart';
import '../seller/product_form_page.dart';
import '../seller/products_page.dart';
import '../seller/program_form_page.dart';
import '../seller/programs_page.dart';
import '../seller/scan_page.dart';
import '../seller/seller_home_page.dart';
import '../seller/shop_customers_page.dart';
import '../seller/shop_form_page.dart';
import '../seller/shop_history_page.dart';

/// บท 3 (งานครั้งที่ 1 Layout): หน้ารวมทุกหน้าจอ ใช้ตรวจ layout ก่อนเชื่อมหน้าจริงในบท 4
class PageGalleryPage extends StatelessWidget {
  const PageGalleryPage({super.key});

  static final _groups = <String, Map<String, WidgetBuilder>>{
    'เข้าสู่ระบบ (ไม่นับจำนวนหน้า)': {
      'Splash': (_) => const SplashPage(),
      'Login': (_) => const LoginPage(),
      'Register': (_) => const RegisterPage(),
      'Forgot password': (_) => const ForgotPasswordPage(),
    },
    'ลูกค้า': {
      '1 รายการร้าน': (_) => const ShopListPage(),
      '2 รายละเอียดร้าน': (_) => const ShopDetailPage(shopId: 1),
      '3 บัตรสะสมแต้ม': (_) => const CardsPage(),
      '4 รายละเอียดบัตร': (_) => const CardDetailPage(cardId: 301),
      '5 QR สมาชิก': (_) => const MemberQrPage(),
      '6 การแจ้งเตือน': (_) => const NotificationsPage(),
    },
    'บัญชี (ทุกสิทธิ์)': {
      '7 โปรไฟล์': (_) => const ProfilePage(),
      '8 แก้ไขโปรไฟล์': (_) => const EditProfilePage(),
      '9 เปลี่ยนรหัสผ่าน': (_) => const ChangePasswordPage(),
      '10 ตั้งค่า': (_) => const SettingsPage(),
      '11 ลบบัญชี': (_) => const DeleteAccountPage(),
    },
    'ผู้ขาย': {
      '12 ร้านของฉัน': (_) => const SellerHomePage(),
      '13 ฟอร์มร้าน (เปิด/แก้ไข)': (_) => const ShopFormPage(shopId: 1),
      '14 สินค้า': (_) => const ProductsPage(shopId: 1),
      '15 ฟอร์มสินค้า': (_) => const ProductFormPage(shopId: 1),
      '16 กติกาแลกแต้ม': (_) => const ProgramsPage(shopId: 1),
      '17 ฟอร์มกติกา': (_) => const ProgramFormPage(shopId: 1),
      '18 สแกน QR': (_) => const ScanPage(shopId: 1),
      '19 ให้แต้ม/แลกรางวัล': (_) => const GrantPage(shopId: 1, memberCode: 'M7WX9MRX'),
      '20 ประวัติร้าน': (_) => const ShopHistoryPage(shopId: 1),
      '21 ลูกค้าของร้าน': (_) => const ShopCustomersPage(shopId: 1),
    },
    'ผู้ดูแลระบบ': {
      '22 ภาพรวมระบบ': (_) => const AdminHomePage(),
      '23 จัดการร้าน': (_) => const ShopApprovalsPage(),
      '24 ผู้ใช้': (_) => const UsersPage(),
      '25 จัดการผู้ใช้': (_) => const UserEditPage(
            user: Member(id: 5, name: 'สมหญิง ใจดี', email: 'somying@example.com', memberCode: 'MSOMY005'),
          ),
      '26 ส่งประกาศ': (_) => const BroadcastPage(),
    },
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('หน้าจอทั้งหมด (บท 3)')),
      body: ListView(
        children: [
          for (final group in _groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              child: Text(group.key, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
            for (final page in group.value.entries)
              ListTile(
                title: Text(page.key),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: page.value)),
              ),
          ],
        ],
      ),
    );
  }
}
