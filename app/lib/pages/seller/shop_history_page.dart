import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/point_transaction.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] ประวัติการให้แต้ม/แลกรางวัลของร้าน
class ShopHistoryPage extends StatelessWidget {
  const ShopHistoryPage({super.key, required this.shopId});
  final int shopId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ประวัติของร้าน')),
      body: AsyncView<List<PointTransaction>>(
        load: () => Repo.instance.getShopTransactions(shopId),
        builder: (context, list, reload) {
          if (list.isEmpty) return const EmptyView(icon: Icons.history, message: 'ยังไม่มีรายการ');
          final earned = list.where((t) => t.isEarn).fold<int>(0, (a, t) => a + t.points);
          final redeemed = list.where((t) => !t.isEarn).fold<int>(0, (a, t) => a - t.points);
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: StatCard(label: 'แต้มที่ให้', value: number(earned), icon: Icons.add_circle_outline)),
                      const SizedBox(width: 12),
                      Expanded(child: StatCard(label: 'แต้มที่แลก', value: number(redeemed), icon: Icons.card_giftcard, color: Colors.orange)),
                    ],
                  ),
                ),
                for (final t in list)
                  ListTile(
                    leading: Icon(t.isEarn ? Icons.add_circle : Icons.card_giftcard,
                        color: t.isEarn ? Colors.green : Colors.orange),
                    title: Text('${t.customerName ?? '-'} · ${t.points > 0 ? '+' : ''}${t.points} ${t.unitLabel ?? ''}'),
                    subtitle: Text('${t.programName ?? ''}\n${thaiDate(t.createdAt)}${t.amount != null ? ' · ยอด ${baht(t.amount!)}' : ''}'),
                    isThreeLine: true,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
