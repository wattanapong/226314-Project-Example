import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/shop.dart';
import '../../widgets/async_view.dart';
import '../../widgets/coming_soon.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] ร้านของฉัน + ทางลัดงานหน้าร้าน
class SellerHomePage extends StatelessWidget {
  const SellerHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ร้านของฉัน')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => linkInCh4(context, '/open-shop'),
        icon: const Icon(Icons.add_business),
        label: const Text('เปิดร้านใหม่'),
      ),
      body: AsyncView<List<Shop>>(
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
              itemBuilder: (context, i) => _ShopPanel(shop: shops[i]),
            ),
          );
        },
      ),
    );
  }
}

class _ShopPanel extends StatelessWidget {
  const _ShopPanel({required this.shop});
  final Shop shop;

  @override
  Widget build(BuildContext context) {
    final approved = shop.status == ShopStatus.approved;
    final id = shop.id;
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
              onPressed: approved ? () => linkInCh4(context, '/seller/shops/$id/scan') : null,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(approved ? 'สแกน QR ลูกค้า (ให้แต้ม/แลกรางวัล)' : 'รอผู้ดูแลระบบอนุมัติ'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(avatar: const Icon(Icons.edit, size: 18), label: const Text('ข้อมูลร้าน'),
                    onPressed: () => linkInCh4(context, '/seller/shops/$id/edit')),
                ActionChip(avatar: const Icon(Icons.restaurant_menu, size: 18), label: const Text('สินค้า'),
                    onPressed: () => linkInCh4(context, '/seller/shops/$id/products')),
                ActionChip(avatar: const Icon(Icons.loyalty, size: 18), label: const Text('กติกาแลกแต้ม'),
                    onPressed: () => linkInCh4(context, '/seller/shops/$id/programs')),
                ActionChip(avatar: const Icon(Icons.people_outline, size: 18), label: const Text('ลูกค้า'),
                    onPressed: () => linkInCh4(context, '/seller/shops/$id/customers')),
                ActionChip(avatar: const Icon(Icons.history, size: 18), label: const Text('ประวัติ'),
                    onPressed: () => linkInCh4(context, '/seller/shops/$id/history')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
