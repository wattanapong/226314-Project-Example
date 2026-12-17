import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../widgets/common.dart';
import '../auth/auth_header.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_old, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Repo.instance.changePassword(_old.text, _new.text);
      if (!mounted) return;
      showMessage(context, 'เปลี่ยนรหัสผ่านแล้ว');
      Navigator.maybePop(context);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('เปลี่ยนรหัสผ่าน')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _old, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านเดิม'), validator: validatePassword),
            const SizedBox(height: 12),
            TextFormField(controller: _new, obscureText: true, decoration: const InputDecoration(labelText: 'รหัสผ่านใหม่'), validator: validatePassword),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'ยืนยันรหัสผ่านใหม่'),
              validator: (v) => v != _new.text ? 'รหัสผ่านไม่ตรงกัน' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _save, child: const Text('บันทึก')),
          ],
        ),
      ),
    );
  }
}
