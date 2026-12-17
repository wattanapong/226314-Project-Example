import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';

/// [ทุกสิทธิ์] ลบบัญชีถาวร (Google Play กำหนดให้แอปที่มีการสมัครสมาชิกต้องมี)
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _pass = TextEditingController();
  bool _understand = false;
  bool _loading = false;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context,
        title: 'ลบบัญชีถาวร?', message: 'บัตรสะสมแต้ม ประวัติ และร้านของคุณจะถูกลบทั้งหมด กู้คืนไม่ได้', ok: 'ลบบัญชี');
    if (!ok) return;
    setState(() => _loading = true);
    try {
      final messenger = ScaffoldMessenger.of(context);
      await context.read<AuthState>().deleteAccount(_pass.text);
      // AuthState.user = null → router พากลับหน้า Login เอง
      messenger.showSnackBar(const SnackBar(content: Text('ลบบัญชีเรียบร้อยแล้ว')));
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ลบบัญชี')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: scheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'การลบบัญชีจะลบข้อมูลต่อไปนี้ทันทีและถาวร\n• บัตรสะสมแต้มและแต้มคงเหลือทุกร้าน\n• ประวัติการได้/ใช้แต้ม\n• ร้านค้าที่คุณเป็นเจ้าของ\n• การแจ้งเตือนทั้งหมด',
                style: TextStyle(color: scheme.onErrorContainer, height: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('ลบผ่านเว็บได้ที่ $accountDeletionUrl', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 16),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'ยืนยันด้วยรหัสผ่าน'),
            onChanged: (_) => setState(() {}),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _understand,
            onChanged: (v) => setState(() => _understand = v ?? false),
            title: const Text('ฉันเข้าใจว่าข้อมูลจะกู้คืนไม่ได้'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: (_understand && _pass.text.length >= 6 && !_loading) ? _delete : null,
            child: const Text('ลบบัญชีถาวร'),
          ),
        ],
      ),
    );
  }
}
