import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../widgets/common.dart';

/// [ผู้ดูแลระบบ] ส่งประกาศถึงผู้ใช้ทุกคน หรือเฉพาะสิทธิ์ (บท 7: ส่งเป็น push จริง)
class BroadcastPage extends StatefulWidget {
  const BroadcastPage({super.key});

  @override
  State<BroadcastPage> createState() => _BroadcastPageState();
}

class _BroadcastPageState extends State<BroadcastPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  Role? _target;
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await confirmDialog(context,
        title: 'ส่งประกาศ?', message: 'ถึง: ${_target?.label ?? 'ผู้ใช้ทุกคน'}', ok: 'ส่ง');
    if (!ok) return;
    setState(() => _sending = true);
    try {
      await Repo.instance.broadcast(title: _title.text.trim(), body: _body.text.trim(), role: _target);
      if (!mounted) return;
      showMessage(context, 'ส่งประกาศแล้ว');
      _title.clear();
      _body.clear();
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ส่งประกาศ')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<Role?>(
              initialValue: _target,
              decoration: const InputDecoration(labelText: 'ผู้รับ'),
              items: [
                const DropdownMenuItem(value: null, child: Text('ผู้ใช้ทุกคน')),
                for (final r in Role.values) DropdownMenuItem(value: r, child: Text('เฉพาะ${r.label}')),
              ],
              onChanged: (v) => setState(() => _target = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'หัวข้อ'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกหัวข้อ' : null,
            ),
            TextFormField(
              controller: _body,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'ข้อความ'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกข้อความ' : null,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send),
              label: const Text('ส่งประกาศ'),
            ),
          ],
        ),
      ),
    );
  }
}
