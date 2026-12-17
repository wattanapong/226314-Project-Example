import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/loyalty_card.dart';

/// Offline notification: แจ้งเตือนจากในเครื่อง ไม่ต้องมีเน็ต (flutter_local_notifications)
/// - show()                 : แสดงทันที (ใช้แสดง push ตอนแอปเปิดอยู่ด้วย)
/// - scheduleDailyReminder(): ตั้งเวลาเตือนทุกวัน "มีรางวัลรอแลก"
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  static const reminderId = 1;

  static const loyaltyChannel = AndroidNotificationChannel(
    'loyalty',
    'แต้มและรางวัล',
    description: 'แจ้งเมื่อได้รับแต้มหรือแลกรางวัลได้',
    importance: Importance.high,
  );
  static const reminderChannel = AndroidNotificationChannel(
    'reminder',
    'เตือนรางวัลรอแลก',
    description: 'เตือนทุกวันเมื่อมีรางวัลที่ยังไม่ได้แลก',
  );

  /// เรียกเมื่อผู้ใช้แตะแจ้งเตือน (payload = route ที่จะเปิด)
  void Function(String route)? onTap;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));

    const settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) onTap?.call(route);
      },
    );
    await _android?.createNotificationChannel(loyaltyChannel);
    await _android?.createNotificationChannel(reminderChannel);
  }

  /// Android 13+: ขอสิทธิ์ POST_NOTIFICATIONS (แสดง dialog ของระบบ)
  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? true;

  /// แอปถูกเปิดจากการแตะแจ้งเตือนในเครื่องหรือไม่ (ตอนแอปปิดอยู่)
  Future<String?> launchRoute() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp != true) return null;
      return details!.notificationResponse?.payload;
    } catch (_) {
      return null; // เช่น ตอนรัน widget test ที่ไม่มี plugin
    }
  }

  NotificationDetails _details(AndroidNotificationChannel channel) => NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: channel.importance == Importance.high ? Priority.high : Priority.defaultPriority,
        ),
      );

  Future<void> show({required int id, required String title, required String body, String? route}) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(loyaltyChannel),
      payload: route,
    );
  }

  /// เตือนทุกวันตามเวลาที่เลือก (inexact: ไม่ต้องขอสิทธิ์ exact alarm ที่ Google Play จำกัด)
  Future<void> scheduleDailyReminder({required TimeOfDay time, required String title, required String body}) async {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1)); // เลยเวลาวันนี้แล้ว → เริ่มพรุ่งนี้
    await _plugin.zonedSchedule(
      id: reminderId,
      title: title,
      body: body,
      scheduledDate: at,
      notificationDetails: _details(reminderChannel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // ซ้ำทุกวันเวลาเดิม
      payload: 'cards',
    );
  }

  Future<void> cancelReminder() => _plugin.cancel(id: reminderId);

  /// ตั้ง/ยกเลิกการเตือนตามบัตรล่าสุดและค่าตั้งค่าของผู้ใช้
  Future<void> syncRewardReminder(List<LoyaltyCard> cards, {required bool enabled, required TimeOfDay time}) async {
    final ready = cards.where((c) => c.rewardsAvailable > 0).toList();
    if (!enabled || ready.isEmpty) {
      await cancelReminder();
      return;
    }
    final total = ready.fold<int>(0, (sum, c) => sum + c.rewardsAvailable);
    await scheduleDailyReminder(
      time: time,
      title: 'มีรางวัลรอแลก $total สิทธิ์ 🎁',
      body: ready.map((c) => '${c.shopName}: ${c.program.rewardName}').join(', '),
    );
  }
}
