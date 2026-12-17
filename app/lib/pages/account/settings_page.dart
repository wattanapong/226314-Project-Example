import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config.dart';
import '../../data/local_db.dart';
import '../../data/loyalty_repository.dart';
import '../../models/loyalty_card.dart';
import '../../services/notification_service.dart';
import '../../services/push_service.dart';
import '../../state/settings_state.dart';
import '../../widgets/common.dart';

/// [ทุกสิทธิ์] ตั้งค่าแอป – บันทึกถาวรด้วย shared_preferences ผ่าน SettingsState
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// ตั้งการเตือนใหม่ตามค่าล่าสุด (ใช้บัตรจาก server ถ้าได้ ไม่งั้นใช้สำเนาใน SQLite)
  Future<void> _resync(SettingsState s) async {
    List<LoyaltyCard> cards;
    try {
      cards = await Repo.instance.getMyCards();
    } catch (_) {
      cards = await LocalDb.instance.getCachedCards();
    }
    await NotificationService.instance.syncRewardReminder(cards, enabled: s.rewardReminder, time: s.reminderTime);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsState>();
    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่า')),
      body: ListView(
        children: [
          const ListTile(title: Text('ธีม', style: TextStyle(fontWeight: FontWeight.w600))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('สว่าง'), icon: Icon(Icons.light_mode)),
                ButtonSegment(value: ThemeMode.dark, label: Text('มืด'), icon: Icon(Icons.dark_mode)),
                ButtonSegment(value: ThemeMode.system, label: Text('ตามเครื่อง'), icon: Icon(Icons.phone_android)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
          const Divider(height: 32),
          const ListTile(title: Text('การแจ้งเตือน', style: TextStyle(fontWeight: FontWeight.w600))),
          SwitchListTile(
            title: const Text('เตือนเมื่อมีรางวัลรอแลก'),
            subtitle: const Text('Offline notification: ตั้งเวลาในเครื่องทุกวัน'),
            value: settings.rewardReminder,
            onChanged: (on) async {
              if (on) await NotificationService.instance.requestPermission(); // Android 13+
              await settings.setRewardReminder(on);
              await _resync(settings);
            },
          ),
          ListTile(
            enabled: settings.rewardReminder,
            leading: const Icon(Icons.schedule),
            title: const Text('เวลาแจ้งเตือน'),
            trailing: Text(settings.reminderTime.format(context)),
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: settings.reminderTime);
              if (t == null) return;
              await settings.setReminderTime(t);
              await _resync(settings);
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('ทดสอบแจ้งเตือนในเครื่อง'),
            subtitle: const Text('แสดงทันที – ใช้ตรวจว่าอนุญาตสิทธิ์แล้ว'),
            onTap: () async {
              final ok = await NotificationService.instance.requestPermission();
              await NotificationService.instance.show(id: 99, title: 'ทดสอบ Loyalty Shop', body: 'การแจ้งเตือนทำงานปกติ', route: 'inbox');
              if (!ok && context.mounted) showMessage(context, 'ยังไม่ได้อนุญาตการแจ้งเตือน', error: true);
            },
          ),
          ListTile(
            leading: Icon(PushService.instance.available ? Icons.cloud_done_outlined : Icons.cloud_off_outlined),
            title: const Text('Push จาก server (FCM)'),
            subtitle: Text(PushService.instance.available
                ? 'พร้อมรับแจ้งเตือนเมื่อได้แต้ม/ร้านได้รับอนุมัติ'
                : 'ยังไม่ได้ตั้งค่า Firebase (google-services.json)'),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('นโยบายความเป็นส่วนตัว'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => launchUrl(Uri.parse(privacyPolicyUrl), mode: LaunchMode.externalApplication),
          ),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('เวอร์ชัน'), trailing: Text(appVersion)),
        ],
      ),
    );
  }
}
