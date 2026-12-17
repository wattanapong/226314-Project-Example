import 'package:flutter/material.dart';

import '../../data/local_db.dart';
import '../../data/loyalty_repository.dart';
import '../../models/results.dart';
import '../../models/shop.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ลูกค้า] รายละเอียดร้าน: ข้อมูลร้าน, กติกาสะสมแต้ม, เมนู
class ShopDetailPage extends StatelessWidget {
  const ShopDetailPage({super.key, required this.shopId});
  final int shopId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('รายละเอียดร้าน')),
      body: AsyncView<ShopDetail>(
        load: () => Repo.instance.getShop(shopId),
        builder: (context, d, reload) {
          final text = Theme.of(context).textTheme;
          final scheme = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: scheme.primaryContainer,
                child: Row(
                  children: [
                    CategoryAvatar(d.shop.category, size: 72),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.shop.name, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text(d.shop.category, style: text.bodyMedium),
                        ],
                      ),
                    ),
                    _FavoriteButton(shop: d.shop),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(d.shop.description, style: text.bodyLarge),
              ),
              if (d.shop.address != null)
                ListTile(leading: const Icon(Icons.place_outlined), title: Text(d.shop.address!)),
              if (d.shop.phone != null)
                ListTile(leading: const Icon(Icons.phone_outlined), title: Text(d.shop.phone!)),
              const SectionHeader('กติกาสะสมแต้ม'),
              if (d.programs.isEmpty)
                const Padding(padding: EdgeInsets.all(16), child: Text('ร้านนี้ยังไม่มีกติกาสะสมแต้ม')),
              for (final p in d.programs)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Card(
                    color: scheme.secondaryContainer,
                    child: ListTile(
                      leading: Icon(Icons.loyalty, color: scheme.onSecondaryContainer),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(p.ruleText),
                    ),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text('แสดง QR สมาชิกให้ผู้ขายสแกนทุกครั้งที่ซื้อ แต้มจะสะสมต่อเนื่อง'),
              ),
              const SectionHeader('เมนู'),
              for (final p in d.products.where((p) => p.isActive))
                ListTile(
                  leading: const Icon(Icons.restaurant_menu),
                  title: Text(p.name),
                  trailing: Text('${baht(p.price)} / ${p.unitLabel}', style: text.titleSmall),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// ปุ่มหัวใจ: บันทึก/ลบร้านโปรดใน SQLite (บท 6)
class _FavoriteButton extends StatefulWidget {
  const _FavoriteButton({required this.shop});
  final Shop shop;

  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  bool? _isFavorite; // null = กำลังอ่านจากฐานข้อมูล

  @override
  void initState() {
    super.initState();
    LocalDb.instance.getFavorite(widget.shop.id).then((f) {
      if (mounted) setState(() => _isFavorite = f != null);
    });
  }

  Future<void> _toggle() async {
    if (_isFavorite == true) {
      await LocalDb.instance.deleteFavorite(widget.shop.id);
    } else {
      await LocalDb.instance.saveFavorite(widget.shop);
    }
    if (!mounted) return;
    setState(() => _isFavorite = !(_isFavorite ?? false));
    showMessage(context, _isFavorite! ? 'เพิ่มในร้านโปรดแล้ว' : 'นำออกจากร้านโปรดแล้ว');
  }

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: 'ร้านโปรด',
      onPressed: _isFavorite == null ? null : _toggle,
      icon: Icon(_isFavorite == true ? Icons.favorite : Icons.favorite_border),
    );
  }
}
