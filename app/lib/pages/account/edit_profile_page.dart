import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../state/auth_state.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('แก้ไขโปรไฟล์')),
      body: AsyncView<Member>(load: Repo.instance.me, builder: (context, me, _) => _ProfileForm(me: me)),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({required this.me});
  final Member me;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.me.name);
  late final _phone = TextEditingController(text: widget.me.phone ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await Repo.instance.updateProfile(name: _name.text.trim(), phone: _phone.text.trim());
      if (!mounted) return;
      context.read<AuthState>().updateUser(updated); // หน้าโปรไฟล์ที่ watch อยู่จะ rebuild เอง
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
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            initialValue: widget.me.email,
            enabled: false,
            decoration: const InputDecoration(labelText: 'อีเมล (เปลี่ยนไม่ได้)'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'ชื่อที่แสดง'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อ' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'เบอร์โทร (ไม่บังคับ)'),
            validator: (v) => (v != null && v.isNotEmpty && !RegExp(r'^0\d{8,9}$').hasMatch(v)) ? 'เบอร์โทรไม่ถูกต้อง' : null,
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _saving ? null : _save, child: const Text('บันทึก')),
        ],
      ),
    );
  }
}
