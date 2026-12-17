import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/loyalty_repository.dart';
import 'notification_service.dart';

/// ข้อความที่มาถึงตอนแอปปิด/อยู่ background (ต้องเป็นฟังก์ชันระดับบนสุด)
/// notification message ระบบแสดงเองอยู่แล้ว จึงไม่ต้องทำอะไรเพิ่ม
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('background push: ${message.messageId}');
}

/// Online notification: รับ push จาก server ผ่าน Firebase Cloud Messaging
/// server ส่งเมื่อ: ได้แต้ม/แลกรางวัล, ร้านได้รับอนุมัติ, admin ประกาศ
class PushService {
  PushService._();
  static final PushService instance = PushService._();

  bool available = false; // false = ยังไม่ได้วาง google-services.json
  String? _token; // FID (Firebase Installation ID) ของเครื่องนี้
  bool _signedIn = false; // ส่ง FID ให้ server เฉพาะตอน login อยู่

  /// เรียกเมื่อผู้ใช้แตะ push (ส่ง route ไปให้ router)
  void Function(String route)? onOpen;

  /// route ที่ค้างไว้เมื่อแอปถูกเปิดจาก push ตอนปิดอยู่
  String? pendingRoute;

  /// แปลง data ของ push เป็นหน้าที่จะเปิด ('inbox' = กล่องแจ้งเตือนของสิทธิ์นั้น)
  static String routeFor(Map<String, dynamic> data) => switch (data['type']) {
        'earn' || 'redeem' || 'reward_ready' when data['membership_id'] != null => '/card/${data['membership_id']}',
        'shop_pending' => '/admin/shops',
        'shop_status' => '/seller',
        _ => 'inbox',
      };

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase ยังไม่ได้ตั้งค่า – ปิด push ไว้ ($e)');
      return;
    }
    available = true;
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

    // แอปเปิดอยู่ (foreground): FCM ไม่แสดงแจ้งเตือนเอง → ใช้ local notification แสดงแทน
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n == null) return;
      NotificationService.instance.show(
        id: message.hashCode,
        title: n.title ?? '',
        body: n.body ?? '',
        route: routeFor(message.data),
      );
    });

    // แอปอยู่ background แล้วผู้ใช้แตะแจ้งเตือน
    FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpen?.call(routeFor(m.data)));

    // แอปปิดอยู่แล้วถูกเปิดจากการแตะแจ้งเตือน
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) pendingRoute = routeFor(initial.data);

    // firebase_messaging 17+: ใช้ register() + onRegistered แทน getToken()/onTokenRefresh (deprecated)
    // listen ไว้ก่อนเรียก register() · ถูกเรียกเมื่อ register() สำเร็จ และทุกครั้งที่ FID เปลี่ยน
    FirebaseMessaging.instance.onRegistered.listen((fid) {
      _token = fid;
      if (!_signedIn) return;
      Repo.instance.registerDevice(fid).catchError((Object e) => debugPrint('register FID: $e'));
    });
  }

  /// หลัง login: ขอสิทธิ์แจ้งเตือน แล้วส่ง FID ไปเก็บที่ server (ตาราง device_tokens)
  Future<void> registerDevice() async {
    if (!available) return;
    try {
      await FirebaseMessaging.instance.requestPermission(); // Android 13+ แสดง dialog
      _signedIn = true;
      // FID จะมาทาง onRegistered (ด้านบน) แล้วถูกส่งให้ server · เรียกซ้ำได้ ได้ FID เดิม
      await FirebaseMessaging.instance.register();
    } catch (e) {
      debugPrint('register device failed: $e');
    }
  }

  /// ก่อน logout: ลบ FID ออกจาก server (ไม่ให้เครื่องนี้ได้รับ push ของบัญชีเดิม)
  Future<void> unregisterDevice() async {
    _signedIn = false;
    if (!available || _token == null) return;
    try {
      await Repo.instance.unregisterDevice(_token!);
    } catch (e) {
      debugPrint('unregister device failed: $e');
    }
  }
}
