import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ค่าตั้งค่าเล็ก ๆ เก็บถาวรด้วย shared_preferences (ไม่ใช่ข้อมูลลับ)
class SettingsState extends ChangeNotifier {
  SettingsState(this._prefs);
  final SharedPreferences _prefs;

  static Future<SettingsState> load() async => SettingsState(await SharedPreferences.getInstance());

  ThemeMode get themeMode => ThemeMode.values.byName(_prefs.getString('theme_mode') ?? ThemeMode.system.name);
  bool get rewardReminder => _prefs.getBool('reward_reminder') ?? true;
  TimeOfDay get reminderTime => TimeOfDay(
        hour: _prefs.getInt('reminder_hour') ?? 18,
        minute: _prefs.getInt('reminder_minute') ?? 0,
      );

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString('theme_mode', mode.name);
    notifyListeners(); // MaterialApp เปลี่ยนธีมทันที
  }

  Future<void> setRewardReminder(bool on) async {
    await _prefs.setBool('reward_reminder', on);
    notifyListeners();
  }

  Future<void> setReminderTime(TimeOfDay t) async {
    await _prefs.setInt('reminder_hour', t.hour);
    await _prefs.setInt('reminder_minute', t.minute);
    notifyListeners();
  }
}
