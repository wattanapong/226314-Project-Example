import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'models/member.dart';
import 'models/product.dart';
import 'models/program.dart';
import 'pages/account/change_password_page.dart';
import 'pages/account/delete_account_page.dart';
import 'pages/account/edit_profile_page.dart';
import 'pages/account/profile_page.dart';
import 'pages/account/settings_page.dart';
import 'pages/admin/admin_home_page.dart';
import 'pages/admin/broadcast_page.dart';
import 'pages/admin/shop_approvals_page.dart';
import 'pages/admin/user_edit_page.dart';
import 'pages/admin/users_page.dart';
import 'pages/auth/forgot_password_page.dart';
import 'pages/auth/login_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/auth/splash_page.dart';
import 'pages/customer/card_detail_page.dart';
import 'pages/customer/cards_page.dart';
import 'pages/customer/favorites_page.dart';
import 'pages/customer/member_qr_page.dart';
import 'pages/customer/notifications_page.dart';
import 'pages/customer/shop_detail_page.dart';
import 'pages/customer/shop_list_page.dart';
import 'pages/seller/grant_page.dart';
import 'pages/seller/product_form_page.dart';
import 'pages/seller/products_page.dart';
import 'pages/seller/program_form_page.dart';
import 'pages/seller/programs_page.dart';
import 'pages/seller/scan_page.dart';
import 'pages/seller/seller_home_page.dart';
import 'pages/seller/shop_customers_page.dart';
import 'pages/seller/shop_form_page.dart';
import 'pages/seller/shop_history_page.dart';
import 'state/auth_state.dart';
import 'widgets/scaffold_with_nav_bar.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// หน้าแรกของแต่ละสิทธิ์
String homeFor(Role? role) => switch (role) {
      Role.admin => '/admin',
      Role.seller => '/seller',
      _ => '/home',
    };

const _publicPaths = {'/login', '/register', '/forgot'};

// แท็บล่างของแต่ละสิทธิ์ (ถ้า role เปลี่ยน เช่น ลูกค้าได้รับอนุมัติเป็นผู้ขาย จะถูกพาไปแท็บของสิทธิ์ใหม่)
const _shellPaths = {
  Role.customer: {'/home', '/cards', '/notifications', '/profile'},
  Role.seller: {'/seller', '/seller/cards', '/seller/notifications', '/seller/profile'},
  Role.admin: {'/admin', '/admin/shops', '/admin/users', '/admin/profile'},
};

int _id(GoRouterState s, [String name = 'id']) => int.parse(s.pathParameters[name]!);

GoRouter createRouter(AuthState auth) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: auth, // login/logout → ประเมิน redirect ใหม่อัตโนมัติ
    redirect: (context, state) {
      final path = state.matchedLocation;
      if (auth.initializing) return path == '/splash' ? null : '/splash';
      if (!auth.isLoggedIn) return _publicPaths.contains(path) ? null : '/login';
      // login แล้วไม่ควรค้างที่หน้า splash/login/register
      if (path == '/splash' || _publicPaths.contains(path)) return homeFor(auth.role);
      // ป้องกันการพิมพ์ URL เข้าหน้าของสิทธิ์อื่น
      if (path.startsWith('/admin') && auth.role != Role.admin) return homeFor(auth.role);
      if (path.startsWith('/seller') && auth.role == Role.customer) return homeFor(auth.role);
      for (final entry in _shellPaths.entries) {
        if (entry.key != auth.role && entry.value.contains(path)) return homeFor(auth.role);
      }
      return null; // ไปตามที่ขอ
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(child: Text('ไม่พบหน้า ${state.uri}')),
    ),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordPage()),

      // ---------- ลูกค้า: แท็บล่าง 4 แท็บ ----------
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ScaffoldWithNavBar(shell: shell, items: const [
          NavItem(Icons.storefront_outlined, Icons.storefront, 'ร้านค้า'),
          NavItem(Icons.style_outlined, Icons.style, 'บัตรสะสม'),
          NavItem(Icons.notifications_outlined, Icons.notifications, 'แจ้งเตือน'),
          NavItem(Icons.person_outline, Icons.person, 'บัญชี'),
        ]),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const ShopListPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cards', builder: (_, _) => const CardsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/notifications', builder: (_, _) => const NotificationsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfilePage())]),
        ],
      ),

      // ---------- ผู้ขาย ----------
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ScaffoldWithNavBar(shell: shell, items: const [
          NavItem(Icons.store_outlined, Icons.store, 'ร้านของฉัน'),
          NavItem(Icons.style_outlined, Icons.style, 'บัตรสะสม'),
          NavItem(Icons.notifications_outlined, Icons.notifications, 'แจ้งเตือน'),
          NavItem(Icons.person_outline, Icons.person, 'บัญชี'),
        ]),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/seller', builder: (_, _) => const SellerHomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/seller/cards', builder: (_, _) => const CardsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/seller/notifications', builder: (_, _) => const NotificationsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/seller/profile', builder: (_, _) => const ProfilePage())]),
        ],
      ),

      // ---------- ผู้ดูแลระบบ ----------
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ScaffoldWithNavBar(shell: shell, items: const [
          NavItem(Icons.dashboard_outlined, Icons.dashboard, 'ภาพรวม'),
          NavItem(Icons.storefront_outlined, Icons.storefront, 'ร้านค้า'),
          NavItem(Icons.people_outline, Icons.people, 'ผู้ใช้'),
          NavItem(Icons.person_outline, Icons.person, 'บัญชี'),
        ]),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/admin', builder: (_, _) => const AdminHomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/shops', builder: (_, _) => const ShopApprovalsPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/users', builder: (_, _) => const UsersPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/profile', builder: (_, _) => const ProfilePage())]),
        ],
      ),

      // ---------- หน้าเต็มจอ (push ทับแท็บ, ปุ่ม Back กลับได้) ----------
      GoRoute(path: '/shop/:id', builder: (_, s) => ShopDetailPage(shopId: _id(s))),
      GoRoute(path: '/card/:id', builder: (_, s) => CardDetailPage(cardId: _id(s))),
      GoRoute(path: '/qr', builder: (_, _) => const MemberQrPage()),
      GoRoute(path: '/favorites', builder: (_, _) => const FavoritesPage()),
      GoRoute(path: '/open-shop', builder: (_, _) => const ShopFormPage()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(path: '/profile/edit', builder: (_, _) => const EditProfilePage()),
      GoRoute(path: '/profile/password', builder: (_, _) => const ChangePasswordPage()),
      GoRoute(path: '/profile/delete', builder: (_, _) => const DeleteAccountPage()),

      // งานของร้าน (ต้องเป็น seller/admin – ตรวจใน redirect ด้านบน)
      GoRoute(path: '/seller/shops/:id/edit', builder: (_, s) => ShopFormPage(shopId: _id(s))),
      GoRoute(path: '/seller/shops/:id/products', builder: (_, s) => ProductsPage(shopId: _id(s))),
      GoRoute(
        path: '/seller/shops/:id/products/form',
        builder: (_, s) => ProductFormPage(shopId: _id(s), product: s.extra as Product?), // extra = สินค้าที่จะแก้ (null = เพิ่มใหม่)
      ),
      GoRoute(path: '/seller/shops/:id/programs', builder: (_, s) => ProgramsPage(shopId: _id(s))),
      GoRoute(
        path: '/seller/shops/:id/programs/form',
        builder: (_, s) => ProgramFormPage(shopId: _id(s), program: s.extra as Program?),
      ),
      GoRoute(path: '/seller/shops/:id/scan', builder: (_, s) => ScanPage(shopId: _id(s))),
      GoRoute(
        path: '/seller/shops/:id/grant/:code',
        builder: (_, s) => GrantPage(shopId: _id(s), memberCode: s.pathParameters['code']!),
      ),
      GoRoute(path: '/seller/shops/:id/history', builder: (_, s) => ShopHistoryPage(shopId: _id(s))),
      GoRoute(path: '/seller/shops/:id/customers', builder: (_, s) => ShopCustomersPage(shopId: _id(s))),
      GoRoute(path: '/admin/broadcast', builder: (_, _) => const BroadcastPage()),
      GoRoute(path: '/admin/users/:id', builder: (_, s) => UserEditPage(user: s.extra! as Member)),
    ],
  );
}
