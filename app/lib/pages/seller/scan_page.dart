import 'package:flutter/material.dart';

import '../../widgets/coming_soon.dart';

/// [ผู้ขาย] รับรหัสสมาชิกจากลูกค้า
/// บท 3: กรอกรหัสด้วยมือ · บท 6: สแกน QR ด้วยกล้อง (mobile_scanner + permission)
class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.shopId});
  final int shopId;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _found(String code) {
    final c = code.trim().toUpperCase();
    if (c.isEmpty) return;
    linkInCh4(context, '/seller/shops/${widget.shopId}/grant/$c');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('สแกน QR ลูกค้า')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20)),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      border: Border.all(color: scheme.primary, width: 4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  const Positioned(
                    bottom: 20,
                    child: Text('ภาพจากกล้อง (บท 6)', style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text('หรือกรอกรหัสสมาชิก'),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'เช่น M7WX9MRX', prefixIcon: Icon(Icons.badge_outlined)),
            onSubmitted: _found,
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => _found(_code.text), child: const Text('ค้นหาสมาชิก')),
        ],
      ),
    );
  }
}
