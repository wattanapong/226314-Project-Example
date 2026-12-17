import 'package:flutter/material.dart';

/// [ทุกสิทธิ์] ตั้งค่าแอป
/// บท 3: เก็บค่าใน State ชั่วคราว · บท 6: บันทึกถาวรด้วย shared_preferences
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  ThemeMode _themeMode = ThemeMode.system;
  bool _rewardReminder = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _reminderTime);
    if (t != null) setState(() => _reminderTime = t);
  }

  @override
  Widget build(BuildContext context) {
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
              selected: {_themeMode},
              onSelectionChanged: (s) => setState(() => _themeMode = s.first),
            ),
          ),
          const Divider(height: 32),
          SwitchListTile(
            title: const Text('เตือนเมื่อมีรางวัลรอแลก'),
            subtitle: const Text('แจ้งเตือนในเครื่องทุกวัน (ทำงานแม้ไม่มีเน็ต)'),
            value: _rewardReminder,
            onChanged: (v) => setState(() => _rewardReminder = v),
          ),
          ListTile(
            enabled: _rewardReminder,
            leading: const Icon(Icons.schedule),
            title: const Text('เวลาแจ้งเตือน'),
            trailing: Text(_reminderTime.format(context)),
            onTap: _pickTime,
          ),
          const Divider(height: 32),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('เวอร์ชัน'), trailing: Text('1.0.0')),
        ],
      ),
    );
  }
}
