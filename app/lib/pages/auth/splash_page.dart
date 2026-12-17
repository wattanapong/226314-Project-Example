import 'package:flutter/material.dart';

/// หน้าเปิดแอป (บท 4: ใช้ระหว่างตรวจว่าเคย login ไว้หรือไม่)
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset('assets/icon/icon.png', width: 112, height: 112),
            ),
            const SizedBox(height: 20),
            Text('Loyalty Shop',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.w700)),
            Text('สะสมแต้มทุกร้าน ในแอปเดียว', style: TextStyle(color: scheme.onPrimary)),
            const SizedBox(height: 32),
            CircularProgressIndicator(color: scheme.onPrimary),
          ],
        ),
      ),
    );
  }
}
