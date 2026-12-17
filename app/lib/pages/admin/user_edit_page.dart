import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../widgets/common.dart';

/// [ผู้ดูแลระบบ] เปลี่ยนสิทธิ์ / ระงับผู้ใช้
class UserEditPage extends StatefulWidget {
  const UserEditPage({super.key, required this.user});
  final Member user;

  @override
  State<UserEditPage> createState() => _UserEditPageState();
}

class _UserEditPageState extends State<UserEditPage> {
  late Role _role = widget.user.role;
  late bool _active = widget.user.isActive;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await Repo.instance.updateUser(widget.user.id, role: _role, isActive: _active);
      if (!mounted) return;
      showMessage(context, 'บันทึกแล้ว');
      Navigator.maybePop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('จัดการผู้ใช้')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 28, child: Text(u.name.characters.first, style: const TextStyle(fontSize: 24))),
            title: Text(u.name, style: Theme.of(context).textTheme.titleLarge),
            subtitle: Text('${u.email}\nรหัสสมาชิก ${u.memberCode}'),
            isThreeLine: true,
          ),
          const Divider(height: 32),
          const Text('สิทธิ์การใช้งาน', style: TextStyle(fontWeight: FontWeight.w600)),
          RadioGroup<Role>(
            groupValue: _role,
            onChanged: (v) => setState(() => _role = v ?? _role),
            child: Column(
              children: [
                for (final r in Role.values) RadioListTile<Role>(value: r, title: Text(r.label)),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('เปิดใช้งานบัญชี'),
            subtitle: const Text('ปิดเพื่อระงับการเข้าสู่ระบบ'),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _saving ? null : _save, child: const Text('บันทึก')),
        ],
      ),
    );
  }
}
