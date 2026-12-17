import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/results.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] ลูกค้าที่มีบัตรของร้าน เรียงตามแต้ม
class ShopCustomersPage extends StatelessWidget {
  const ShopCustomersPage({super.key, required this.shopId});
  final int shopId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ลูกค้าของร้าน')),
      body: AsyncView<List<ShopCustomer>>(
        load: () => Repo.instance.getShopCustomers(shopId),
        builder: (context, list, reload) {
          if (list.isEmpty) return const EmptyView(icon: Icons.people_outline, message: 'ยังไม่มีลูกค้าสะสมแต้ม');
          final sorted = [...list]..sort((a, b) => b.points.compareTo(a.points));
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              itemCount: sorted.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = sorted[i];
                final ready = c.points ~/ c.pointsRequired;
                return ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(c.name),
                  subtitle: Text('${c.programName}\nล่าสุด ${timeAgo(c.updatedAt)}'),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${c.points} ${c.unitLabel}', style: Theme.of(context).textTheme.titleMedium),
                      if (ready > 0) Text('แลกได้ $ready', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
