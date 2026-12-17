import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../widgets/async_view.dart';

/// [ลูกค้า] QR สมาชิก: ให้ผู้ขายสแกนเพื่อให้แต้ม/แลกรางวัล
/// บท 3: แสดงรหัสสมาชิกเป็นข้อความ · บท 6: วาด QR จริงด้วย qr_flutter
class MemberQrPage extends StatelessWidget {
  const MemberQrPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('QR สมาชิก')),
      body: AsyncView<Member>(
        load: Repo.instance.me,
        builder: (context, me, reload) => Center(
          child: Padding(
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
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Icon(Icons.qr_code_2, size: 180, color: scheme.onSurface),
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
      ),
    );
  }
}
