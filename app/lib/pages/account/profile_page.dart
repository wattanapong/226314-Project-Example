import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../widgets/async_view.dart';
import '../../widgets/coming_soon.dart';

/// [ทุกสิทธิ์] โปรไฟล์ + เมนูบัญชี
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('บัญชีของฉัน')),
      body: AsyncView<Member>(
        load: Repo.instance.me,
        builder: (context, me, reload) {
          final scheme = Theme.of(context).colorScheme;
          return ListView(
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
              if (me.role == Role.customer)
                ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: const Text('QR สมาชิก'),
                  subtitle: Text(me.memberCode),
                  onTap: () => linkInCh4(context, '/qr'),
                ),
              if (me.role == Role.customer)
                ListTile(
                  leading: const Icon(Icons.add_business_outlined),
                  title: const Text('เปิดร้านของฉัน'),
                  subtitle: const Text('ส่งคำขอให้ผู้ดูแลระบบอนุมัติ'),
                  onTap: () => linkInCh4(context, '/open-shop'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('แก้ไขโปรไฟล์'),
                onTap: () => linkInCh4(context, '/profile/edit'),
              ),
              ListTile(
                leading: const Icon(Icons.password),
                title: const Text('เปลี่ยนรหัสผ่าน'),
                onTap: () => linkInCh4(context, '/profile/password'),
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('ตั้งค่า'),
                onTap: () => linkInCh4(context, '/settings'),
              ),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: scheme.error),
                title: Text('ลบบัญชี', style: TextStyle(color: scheme.error)),
                onTap: () => linkInCh4(context, '/profile/delete'),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('ออกจากระบบ'),
                onTap: () => linkInCh4(context, '/login'),
              ),
            ],
          );
        },
      ),
    );
  }
}
