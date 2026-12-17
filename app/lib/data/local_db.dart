import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/loyalty_card.dart';
import '../models/shop.dart';

/// ร้านโปรด 1 รายการ (เก็บในเครื่องเท่านั้น)
class FavoriteShop {
  final int shopId;
  final String name;
  final String category;
  final String note; // โน้ตส่วนตัว เช่น "สั่งเผ็ดน้อย"
  final DateTime createdAt;

  const FavoriteShop({required this.shopId, required this.name, required this.category, this.note = '', required this.createdAt});

  factory FavoriteShop.fromRow(Map<String, Object?> r) => FavoriteShop(
        shopId: r['shop_id'] as int,
        name: r['name'] as String,
        category: r['category'] as String,
        note: (r['note'] ?? '') as String,
        createdAt: DateTime.parse(r['created_at'] as String),
      );
}

/// ฐานข้อมูล SQLite ของแอป (Singleton)
/// - favorites   : ร้านโปรด CRUD ครบ (ใช้ได้แม้ไม่มีเน็ต)
/// - cards_cache : สำเนาบัตรสะสมแต้มล่าสุด → เปิดดูได้ตอนออฟไลน์
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  /// true เมื่อเรียก server ไม่ได้ (หน้าจอแสดงแถบ "ออฟไลน์")
  static final ValueNotifier<bool> offline = ValueNotifier(false);

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'loyalty.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE favorites (
            shop_id    INTEGER PRIMARY KEY,
            name       TEXT NOT NULL,
            category   TEXT NOT NULL,
            note       TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE cards_cache (
            id         INTEGER PRIMARY KEY,
            json       TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )''');
      },
      // เพิ่มคอลัมน์/ตารางภายหลัง: เพิ่ม version แล้วเขียน onUpgrade
    );
  }

  // ---------- favorites: CRUD ----------
  /// CREATE / UPDATE (upsert) – ถ้ามีอยู่แล้วจะแทนที่
  Future<void> saveFavorite(Shop shop, {String note = ''}) async {
    await (await db).insert(
      'favorites',
      {
        'shop_id': shop.id,
        'name': shop.name,
        'category': shop.category,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// READ ทั้งหมด (ใหม่สุดก่อน)
  Future<List<FavoriteShop>> getFavorites() async {
    final rows = await (await db).query('favorites', orderBy: 'created_at DESC');
    return rows.map(FavoriteShop.fromRow).toList();
  }

  /// READ ทีละร้าน (null = ยังไม่เป็นร้านโปรด)
  Future<FavoriteShop?> getFavorite(int shopId) async {
    final rows = await (await db).query('favorites', where: 'shop_id = ?', whereArgs: [shopId], limit: 1);
    return rows.isEmpty ? null : FavoriteShop.fromRow(rows.first);
  }

  /// UPDATE เฉพาะโน้ต
  Future<int> updateFavoriteNote(int shopId, String note) async =>
      (await db).update('favorites', {'note': note}, where: 'shop_id = ?', whereArgs: [shopId]);

  /// DELETE
  Future<int> deleteFavorite(int shopId) async =>
      (await db).delete('favorites', where: 'shop_id = ?', whereArgs: [shopId]);

  // ---------- cards_cache ----------
  /// แทนที่สำเนาทั้งหมดด้วยข้อมูลล่าสุดจาก server (ทำใน transaction เดียว)
  Future<void> saveCards(List<LoyaltyCard> cards) async {
    final now = DateTime.now().toIso8601String();
    await (await db).transaction((txn) async {
      await txn.delete('cards_cache');
      final batch = txn.batch();
      for (final c in cards) {
        batch.insert('cards_cache', {'id': c.id, 'json': jsonEncode(c.toJson()), 'updated_at': now});
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<LoyaltyCard>> getCachedCards() async {
    final rows = await (await db).query('cards_cache');
    return [for (final r in rows) LoyaltyCard.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>)];
  }

  /// ลบข้อมูลส่วนตัวทั้งหมด (logout / ลบบัญชี)
  Future<void> clearAll() async {
    final d = await db;
    await d.delete('favorites');
    await d.delete('cards_cache');
  }
}
