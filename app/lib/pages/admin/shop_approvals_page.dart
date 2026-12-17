import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/shop.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ดูแลระบบ] อนุมัติ/ระงับร้าน (แท็บตามสถานะ)
class ShopApprovalsPage extends StatefulWidget {
  const ShopApprovalsPage({super.key});

  @override
  State<ShopApprovalsPage> createState() => _ShopApprovalsPageState();
}

class _ShopApprovalsPageState extends State<ShopApprovalsPage> {
  int _version = 0;
  static const _tabs = [ShopStatus.pending, ShopStatus.approved, ShopStatus.suspended];

  Future<void> _set(Shop shop, ShopStatus status) async {
    try {
      await Repo.instance.setShopStatus(shop.id, status);
      if (!mounted) return;
      showMessage(context, '${shop.name}: ${status.label}');
      setState(() => _version++);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('จัดการร้านค้า'),
          bottom: TabBar(tabs: [for (final t in _tabs) Tab(text: t.label)]),
        ),
        body: TabBarView(
          children: [
            for (final status in _tabs)
              AsyncView<List<Shop>>(
                key: ValueKey('$status-$_version'),
                load: () => Repo.instance.getAdminShops(status: status),
                builder: (context, shops, reload) {
                  if (shops.isEmpty) return EmptyView(icon: Icons.inbox_outlined, message: 'ไม่มีร้าน${status.label}');
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: shops.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final s = shops[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CategoryAvatar(s.category),
                                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${s.category} · เจ้าของ ${s.ownerName ?? '-'}\n${s.description}'),
                                isThreeLine: true,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (status != ShopStatus.approved)
                                    FilledButton.tonal(onPressed: () => _set(s, ShopStatus.approved), child: const Text('อนุมัติ')),
                                  const SizedBox(width: 8),
                                  if (status == ShopStatus.pending)
                                    OutlinedButton(onPressed: () => _set(s, ShopStatus.rejected), child: const Text('ไม่อนุมัติ')),
                                  if (status == ShopStatus.approved)
                                    OutlinedButton(onPressed: () => _set(s, ShopStatus.suspended), child: const Text('ระงับ')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
