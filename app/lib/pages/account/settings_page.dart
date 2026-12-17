import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/settings_state.dart';

/// [ทุกสิทธิ์] ตั้งค่าแอป – บันทึกถาวรด้วย shared_preferences ผ่าน SettingsState
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
          SwitchListTile(
            title: const Text('เตือนเมื่อมีรางวัลรอแลก'),
            subtitle: const Text('แจ้งเตือนในเครื่องทุกวัน (ทำงานแม้ไม่มีเน็ต)'),
            value: settings.rewardReminder,
            onChanged: settings.setRewardReminder,
          ),
          ListTile(
            enabled: settings.rewardReminder,
            leading: const Icon(Icons.schedule),
            title: const Text('เวลาแจ้งเตือน'),
            trailing: Text(settings.reminderTime.format(context)),
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: settings.reminderTime);
              if (t != null) await settings.setReminderTime(t);
            },
          ),
          const Divider(height: 32),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('เวอร์ชัน'), trailing: Text('1.0.0')),
        ],
      ),
    );
  }
}
