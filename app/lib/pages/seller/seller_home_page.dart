import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/shop.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] ร้านของฉัน + ทางลัดงานหน้าร้าน
class SellerHomePage extends StatefulWidget {
  const SellerHomePage({super.key});

  @override
  State<SellerHomePage> createState() => _SellerHomePageState();
}

class _SellerHomePageState extends State<SellerHomePage> {
  int _version = 0;

  /// เปิดหน้าอื่นแล้วโหลดรายการร้านใหม่เมื่อกลับมา (ข้อมูลร้านอาจถูกแก้)
  Future<void> _go(String path) async {
    await context.push(path);
    if (mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ร้านของฉัน')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _go('/open-shop'),
        icon: const Icon(Icons.add_business),
        label: const Text('เปิดร้านใหม่'),
      ),
      body: AsyncView<List<Shop>>(
        key: ValueKey(_version),
        load: Repo.instance.getMyShops,
        builder: (context, shops, reload) {
          if (shops.isEmpty) {
            return const EmptyView(icon: Icons.storefront_outlined, message: 'ยังไม่มีร้าน กด "เปิดร้านใหม่"');
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: shops.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, i) => _ShopPanel(shop: shops[i], onOpen: _go),
            ),
          );
        },
      ),
    );
  }
}

class _ShopPanel extends StatelessWidget {
  const _ShopPanel({required this.shop, required this.onOpen});
  final Shop shop;
  final Future<void> Function(String path) onOpen;

  @override
  Widget build(BuildContext context) {
    final approved = shop.status == ShopStatus.approved;
    final base = '/seller/shops/${shop.id}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CategoryAvatar(shop.category),
                const SizedBox(width: 12),
                Expanded(child: Text(shop.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                StatusChip(shop.status),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: approved ? () => onOpen('$base/scan') : null,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(approved ? 'สแกน QR ลูกค้า (ให้แต้ม/แลกรางวัล)' : 'รอผู้ดูแลระบบอนุมัติ'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(avatar: const Icon(Icons.edit, size: 18), label: const Text('ข้อมูลร้าน'), onPressed: () => onOpen('$base/edit')),
                ActionChip(avatar: const Icon(Icons.restaurant_menu, size: 18), label: const Text('สินค้า'), onPressed: () => onOpen('$base/products')),
                ActionChip(avatar: const Icon(Icons.loyalty, size: 18), label: const Text('กติกาแลกแต้ม'), onPressed: () => onOpen('$base/programs')),
                ActionChip(avatar: const Icon(Icons.people_outline, size: 18), label: const Text('ลูกค้า'), onPressed: () => onOpen('$base/customers')),
                ActionChip(avatar: const Icon(Icons.history, size: 18), label: const Text('ประวัติ'), onPressed: () => onOpen('$base/history')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
