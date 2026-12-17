import 'package:flutter/material.dart';

/// ธีมกลางของแอป (Material 3) – เปลี่ยนสีหลักที่ seed จุดเดียว ทุกหน้าจะเปลี่ยนตาม
class AppTheme {
  static const seed = Color(0xFFD84315); // ส้มอิฐ ให้ความรู้สึกร้านอาหาร
  static const fontFamily = 'IBMPlexSansThai';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 52), // ปุ่มสูง ≥ 48 dp กดง่าย (ใน ListView จะยืดเต็มความกว้างเอง)
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

/// ไอคอน/สีตามหมวดหมู่ร้าน
class CategoryStyle {
  final IconData icon;
  final Color color;
  const CategoryStyle(this.icon, this.color);

  static CategoryStyle of(String category) => switch (category) {
        'อาหาร' => const CategoryStyle(Icons.ramen_dining, Color(0xFFD84315)),
        'เครื่องดื่ม' => const CategoryStyle(Icons.local_cafe, Color(0xFF6D4C41)),
        'ของหวาน' => const CategoryStyle(Icons.icecream, Color(0xFFAD1457)),
        'บริการ' => const CategoryStyle(Icons.local_laundry_service, Color(0xFF00838F)),
        _ => const CategoryStyle(Icons.storefront, Color(0xFF2E7D32)),
      };
}
