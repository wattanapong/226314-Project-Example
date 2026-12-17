import 'package:flutter/material.dart';

// Ch1: แอปแรกของโปรเจค – ตรวจว่าเครื่องมือครบ (fvm flutter doctor) แล้วรันบน Emulator/มือถือ
// fvm flutter run
void main() => runApp(const LoyaltyApp());

class LoyaltyApp extends StatelessWidget {
  const LoyaltyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Loyalty Shop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFD84315)),
      home: const HelloPage(),
    );
  }
}

class HelloPage extends StatelessWidget {
  const HelloPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loyalty Shop')),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.loyalty, size: 96, color: Color(0xFFD84315)),
            SizedBox(height: 16),
            Text('สะสมแต้มทุกร้าน ในแอปเดียว', style: TextStyle(fontSize: 20)),
            SizedBox(height: 8),
            Text('226314 Mobile Software Development'),
          ],
        ),
      ),
    );
  }
}
