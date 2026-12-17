import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/member.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';

/// [ทุกสิทธิ์] โปรไฟล์ + เมนูบัญชี
/// อ่านผู้ใช้จาก AuthState ด้วย context.watch → แก้โปรไฟล์แล้วหน้านี้อัปเดตทันที
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(context, title: 'ออกจากระบบ?', message: 'คุณต้องเข้าสู่ระบบใหม่ในครั้งถัดไป', ok: 'ออกจากระบบ');
    if (ok && context.mounted) await context.read<AuthState>().logout(); // router พาไปหน้า Login เอง
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthState>().user;
    if (me == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('บัญชีของฉัน')),
      body: RefreshIndicator(
        // ดึงลงเพื่อโหลดข้อมูลบัญชีใหม่ (เช่น หลังร้านได้รับอนุมัติ role จะเปลี่ยนเป็นผู้ขาย)
        onRefresh: context.read<AuthState>().refresh,
        child: ListView(
        children: [
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 44,
            backgroundColor: scheme.primaryContainer,
            child: Text(me.name.characters.first, style: TextStyle(fontSize: 36, color: scheme.onPrimaryContainer)),
          ),
          const SizedBox(height: 12),
          Text(me.name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          Text(me.email, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Center(child: Chip(label: Text(me.role.label))),
          const Divider(height: 32),
          if (me.role != Role.admin)
            ListTile(
              leading: const Icon(Icons.qr_code_2),
              title: const Text('QR สมาชิก'),
              subtitle: Text(me.memberCode),
              onTap: () => context.push('/qr'),
            ),
          if (me.role != Role.admin)
            ListTile(
              leading: const Icon(Icons.add_business_outlined),
              title: const Text('เปิดร้านของฉัน'),
              subtitle: const Text('ส่งคำขอให้ผู้ดูแลระบบอนุมัติ'),
              onTap: () => context.push('/open-shop'),
            ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('แก้ไขโปรไฟล์'),
            onTap: () => context.push('/profile/edit'),
          ),
          ListTile(
            leading: const Icon(Icons.password),
            title: const Text('เปลี่ยนรหัสผ่าน'),
            onTap: () => context.push('/profile/password'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('ตั้งค่า'),
            onTap: () => context.push('/settings'),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: scheme.error),
            title: Text('ลบบัญชี', style: TextStyle(color: scheme.error)),
            onTap: () => context.push('/profile/delete'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('ออกจากระบบ'),
            onTap: () => _logout(context),
          ),
        ],
      ),
      ),
    );
  }
}
