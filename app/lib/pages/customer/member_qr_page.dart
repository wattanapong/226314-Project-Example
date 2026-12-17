import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../state/auth_state.dart';

/// [ลูกค้า] QR สมาชิก: ให้ผู้ขายสแกนเพื่อให้แต้ม/แลกรางวัล (ใช้ได้แม้ออฟไลน์ เพราะสร้าง QR ในเครื่อง)
class MemberQrPage extends StatelessWidget {
  const MemberQrPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthState>().user;
    if (me == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('QR สมาชิก')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(me.name, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white, // QR ต้องพื้นขาวเสมอ แม้ใช้ธีมมืด
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: QrImageView(data: me.memberCode, size: 220, backgroundColor: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    me.memberCode,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 4, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text('แสดงหน้านี้ให้ผู้ขายสแกนทุกครั้งที่ซื้อ', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
