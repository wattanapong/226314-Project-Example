import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/results.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/stamp_progress.dart';

/// [ลูกค้า] บัตร 1 ใบ: ความคืบหน้า + ประวัติได้/ใช้แต้ม
class CardDetailPage extends StatelessWidget {
  const CardDetailPage({super.key, required this.cardId});
  final int cardId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('บัตรสะสมแต้ม')),
      body: AsyncView<CardDetail>(
        load: () => Repo.instance.getCard(cardId),
        builder: (context, d, reload) {
          final c = d.card;
          final text = Theme.of(context).textTheme;
          final scheme = Theme.of(context).colorScheme;
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: scheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.shopName, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        Text(c.program.ruleText, style: text.bodyMedium),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${c.points}', style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text('${c.program.unitLabel} สะสม', style: text.titleMedium),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        StampProgress(pointsInRound: c.pointsInRound, pointsRequired: c.program.pointsRequired),
                        const SizedBox(height: 12),
                        Text(
                          c.rewardsAvailable > 0
                              ? 'แลก ${c.program.rewardName} ได้ ${c.rewardsAvailable} สิทธิ์ – แจ้งผู้ขายที่ร้าน'
                              : 'อีก ${c.remaining} ${c.program.unitLabel} รับ ${c.program.rewardName}',
                          style: text.titleSmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _MiniStat(label: 'ได้รับทั้งหมด', value: '${c.totalEarned}')),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniStat(label: 'ใช้ไปแล้ว', value: '${c.totalRedeemed}')),
                  ],
                ),
                const SizedBox(height: 16),
                Text('ประวัติ', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                for (final t in d.transactions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: t.isEarn ? Colors.green.shade50 : Colors.orange.shade50,
                      child: Icon(t.isEarn ? Icons.add : Icons.card_giftcard,
                          color: t.isEarn ? Colors.green.shade700 : Colors.orange.shade800),
                    ),
                    title: Text(t.isEarn ? 'ได้รับ ${t.points} ${c.program.unitLabel}' : (t.note ?? 'แลกรางวัล')),
                    subtitle: Text(thaiDate(t.createdAt)),
                    trailing: Text(t.points > 0 ? '+${t.points}' : '${t.points}',
                        style: text.titleMedium?.copyWith(color: t.isEarn ? Colors.green.shade700 : Colors.orange.shade800)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}
