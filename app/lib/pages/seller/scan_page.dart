import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../services/camera_permission.dart';

/// [ผู้ขาย] สแกน QR สมาชิกด้วยกล้อง (หรือกรอกรหัสเอง)
class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.shopId});
  final int shopId;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _code = TextEditingController();
  final _scanner = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  CameraAccess? _access; // null = กำลังขอสิทธิ์
  bool _handling = false; // กันสแกนซ้ำระหว่างเปิดหน้าถัดไป

  @override
  void initState() {
    super.initState();
    _askPermission();
  }

  @override
  void dispose() {
    _code.dispose();
    _scanner.dispose(); // ปิดกล้องทุกครั้ง
    super.dispose();
  }

  Future<void> _askPermission() async {
    final access = await requestCameraAccess();
    if (mounted) setState(() => _access = access);
  }

  Future<void> _found(String code) async {
    final c = code.trim().toUpperCase();
    if (c.isEmpty || _handling) return;
    _handling = true;
    await _scanner.stop();
    if (mounted) await context.push('/seller/shops/${widget.shopId}/grant/$c');
    _handling = false;
    if (mounted && _access == CameraAccess.granted) await _scanner.start(); // กลับมาสแกนคนถัดไป
  }

  Widget _cameraArea() {
    final scheme = Theme.of(context).colorScheme;
    return switch (_access) {
      null => const Center(child: CircularProgressIndicator()),
      CameraAccess.granted => Stack(
          alignment: Alignment.center,
          children: [
            MobileScanner(
              controller: _scanner,
              onDetect: (capture) {
                final value = capture.barcodes.firstOrNull?.rawValue;
                if (value != null) _found(value);
              },
            ),
            Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: scheme.primary, width: 4),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ),
      // ถูกปฏิเสธ: แอปต้องไม่พัง และบอกทางแก้
      CameraAccess.denied => _PermissionMessage(
          message: 'ต้องอนุญาตให้ใช้กล้องเพื่อสแกน QR\nหรือกรอกรหัสสมาชิกด้านล่างแทน',
          button: 'ขอสิทธิ์อีกครั้ง',
          onPressed: _askPermission,
        ),
      CameraAccess.permanentlyDenied => _PermissionMessage(
          message: 'ปิดสิทธิ์กล้องไว้ถาวร\nเปิดได้ที่ ตั้งค่า > แอป > Loyalty Shop > สิทธิ์',
          button: 'เปิดหน้าตั้งค่า',
          onPressed: openAppSettings,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('สแกน QR ลูกค้า'),
        actions: [
          if (_access == CameraAccess.granted)
            IconButton(tooltip: 'ไฟฉาย', icon: const Icon(Icons.flash_on), onPressed: _scanner.toggleTorch),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ColoredBox(color: Colors.black87, child: _cameraArea()),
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

class _PermissionMessage extends StatelessWidget {
  const _PermissionMessage({required this.message, required this.button, required this.onPressed});
  final String message;
  final String button;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined, color: Colors.white70, size: 48),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: onPressed, child: Text(button)),
            ],
          ),
        ),
      );
}
