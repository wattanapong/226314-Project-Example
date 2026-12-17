import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/local_db.dart';
import '../../data/loyalty_repository.dart';
import '../../models/loyalty_card.dart';
import '../../services/notification_service.dart';
import '../../state/settings_state.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';
import '../../widgets/stamp_progress.dart';

/// [ลูกค้า] บัตรสะสมแต้มทั้งหมด
class CardsPage extends StatelessWidget {
  const CardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('บัตรสะสมแต้ม'),
        actions: [
          IconButton(
            tooltip: 'QR สมาชิก',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => context.push('/qr'),
          ),
        ],
      ),
      body: Column(
        children: [
          // บท 6: แถบแจ้งเมื่อแสดงข้อมูลจาก SQLite เพราะต่อ server ไม่ได้
          ValueListenableBuilder<bool>(
            valueListenable: LocalDb.offline,
            builder: (context, offline, _) => offline
                ? MaterialBanner(
                    leading: const Icon(Icons.wifi_off),
                    content: const Text('ออฟไลน์ – แสดงข้อมูลล่าสุดที่บันทึกไว้ในเครื่อง'),
                    actions: [const SizedBox.shrink()],
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: AsyncView<List<LoyaltyCard>>(
        load: () async {
          final settings = context.read<SettingsState>(); // อ่านก่อน await
          final cards = await Repo.instance.getMyCards();
          // บท 7: ตั้งเตือนรายวันในเครื่องถ้ามีรางวัลรอแลก (ทำงานแม้ปิดแอป/ไม่มีเน็ต)
          await NotificationService.instance.syncRewardReminder(
            cards,
            enabled: settings.rewardReminder,
            time: settings.reminderTime,
          );
          return cards;
        },
        builder: (context, cards, reload) {
          if (cards.isEmpty) {
            return const EmptyView(
              icon: Icons.style_outlined,
              message: 'ยังไม่มีบัตรสะสมแต้ม\nแสดง QR ให้ร้านสแกนเมื่อซื้อครั้งแรก',
            );
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => LoyaltyCardTile(
                card: cards[i],
                onTap: () => context.push('/card/${cards[i].id}'),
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

/// การ์ดแสดงบัตร 1 ใบ (ใช้ซ้ำในหน้าอื่นได้)
class LoyaltyCardTile extends StatelessWidget {
  const LoyaltyCardTile({super.key, required this.card, this.onTap});
  final LoyaltyCard card;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryAvatar(card.shopCategory, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(card.shopName, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                        Text(card.program.name, style: text.bodySmall),
                      ],
                    ),
                  ),
                  if (card.rewardsAvailable > 0)
                    Chip(
                      avatar: const Icon(Icons.card_giftcard, size: 18),
                      label: Text('แลกได้ ${card.rewardsAvailable}'),
                      backgroundColor: scheme.tertiaryContainer,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              StampProgress(pointsInRound: card.pointsInRound, pointsRequired: card.program.pointsRequired, size: 22),
              const SizedBox(height: 8),
              Text(
                'สะสม ${card.points} ${card.program.unitLabel} · อีก ${card.remaining} ${card.program.unitLabel} รับ ${card.program.rewardName}',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
