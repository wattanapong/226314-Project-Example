import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/shop.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';
import '../../widgets/shop_tile.dart';

/// [ลูกค้า] หน้าแรก: ค้นหาร้าน + กรองหมวดหมู่
class ShopListPage extends StatefulWidget {
  const ShopListPage({super.key});

  @override
  State<ShopListPage> createState() => _ShopListPageState();
}

class _ShopListPageState extends State<ShopListPage> {
  final _search = TextEditingController();
  String? _category;
  int _version = 0; // เปลี่ยนค่าเพื่อสั่งโหลดใหม่เมื่อค้นหา/กรอง

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ร้านค้า'),
        actions: [
          IconButton(
            tooltip: 'ร้านโปรด',
            icon: const Icon(Icons.favorite_border),
            onPressed: () => context.push('/favorites'),
          ),
          IconButton(
            tooltip: 'แจ้งเตือน',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.go('/notifications'), // สลับไปแท็บแจ้งเตือน
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                hintText: 'ค้นหาร้าน เช่น หมาล่า, ชานม',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _search.clear();
                    _apply();
                  },
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final c in [null, ...shopCategories])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c ?? 'ทั้งหมด'),
                      selected: _category == c,
                      onSelected: (_) {
                        _category = c;
                        _apply();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<Shop>>(
              key: ValueKey('$_version'),
              load: () => Repo.instance.getShops(query: _search.text, category: _category),
              builder: (context, shops, reload) {
                if (shops.isEmpty) {
                  return const EmptyView(icon: Icons.store_mall_directory_outlined, message: 'ไม่พบร้านที่ค้นหา');
                }
                return RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: shops.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => ShopTile(
                      shop: shops[i],
                      onTap: () => context.push('/shop/${shops[i].id}'), // ซ้อนหน้า กด Back กลับได้
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
