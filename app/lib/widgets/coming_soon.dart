import 'package:flutter/material.dart';

/// บท 3 ยังไม่เชื่อมหน้า: ปุ่มที่จะพาไปหน้าอื่นเรียกฟังก์ชันนี้ก่อน (บท 4 จะเปลี่ยนเป็น context.push)
void linkInCh4(BuildContext context, String route) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('เชื่อมไป $route ในบท 4'), behavior: SnackBarBehavior.floating));
}
