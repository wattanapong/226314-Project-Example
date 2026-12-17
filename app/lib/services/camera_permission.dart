import 'package:permission_handler/permission_handler.dart';

/// ผลการขอสิทธิ์กล้อง
enum CameraAccess { granted, denied, permanentlyDenied }

/// ขอสิทธิ์กล้องตอนผู้ใช้จะสแกน (ขอในบริบท ไม่ขอทุกอย่างตอนเปิดแอป)
Future<CameraAccess> requestCameraAccess() async {
  var status = await Permission.camera.status;
  if (status.isGranted) return CameraAccess.granted;
  if (status.isPermanentlyDenied) return CameraAccess.permanentlyDenied;
  status = await Permission.camera.request(); // แสดง dialog ของระบบ
  if (status.isGranted) return CameraAccess.granted;
  return status.isPermanentlyDenied ? CameraAccess.permanentlyDenied : CameraAccess.denied;
}
