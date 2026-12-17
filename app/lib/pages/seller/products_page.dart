import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/product.dart';
import '../../models/results.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] รายการสินค้าของร้าน (ลบด้วยการปัด)
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.shopId});
  final int shopId;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  int _version = 0;

  /// ส่ง product ผ่าน extra (null = เพิ่มใหม่) แล้วรอผลจากฟอร์ม
  Future<void> _openForm([Product? product]) async {
    final saved = await context.push<bool>('/seller/shops/${widget.shopId}/products/form', extra: product);
    if (saved == true && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('สินค้า')),
      floatingActionButton: FloatingActionButton(onPressed: _openForm, child: const Icon(Icons.add)),
      body: AsyncView<ShopDetail>(
        key: ValueKey(_version),
        load: () => Repo.instance.getShop(widget.shopId),
        builder: (context, d, reload) {
          if (d.products.isEmpty) {
            return const EmptyView(icon: Icons.restaurant_menu, message: 'ยังไม่มีสินค้า กด + เพื่อเพิ่ม');
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: d.products.length,
            itemBuilder: (context, i) {
              final p = d.products[i];
              return Dismissible(
                key: ValueKey(p.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (_) => confirmDialog(context, title: 'ลบสินค้า?', message: p.name, ok: 'ลบ'),
                onDismissed: (_) async {
                  setState(() => d.products.removeAt(i)); // เอาออกจาก list ทันที (sync) ก่อน await
                  try {
                    await Repo.instance.deleteProduct(p.id);
                  } catch (e) {
                    if (context.mounted) showMessage(context, '$e', error: true);
                    if (mounted) setState(() => _version++); // ลบไม่สำเร็จ → โหลดใหม่
                  }
                },
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.fastfood)),
                  title: Text(p.name),
                  subtitle: Text('${baht(p.price)} / ${p.unitLabel}${p.isActive ? '' : ' · ซ่อนอยู่'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openForm(p),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
