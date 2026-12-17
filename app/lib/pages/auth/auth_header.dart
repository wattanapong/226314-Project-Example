import 'package:flutter/material.dart';

/// หัวหน้า Login/Register/Forgot ให้หน้าตาเหมือนกัน
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset('assets/icon/icon.png', width: 80, height: 80),
        ),
        const SizedBox(height: 16),
        Text(title, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle, style: text.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 24),
      ],
    );
  }
}

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'กรุณากรอกอีเมล';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())) return 'รูปแบบอีเมลไม่ถูกต้อง';
  return null; // null = ผ่าน
}

String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'กรุณากรอกรหัสผ่าน';
  if (v.length < 6) return 'รหัสผ่านอย่างน้อย 6 ตัวอักษร';
  return null;
}
