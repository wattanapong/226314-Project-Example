import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/app_notification.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ทุกสิทธิ์] กล่องข้อความแจ้งเตือน
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _version = 0;

  Future<void> _readAll() async {
    await Repo.instance.markAllNotificationsRead();
    if (mounted) setState(() => _version++);
  }

  Future<void> _open(AppNotification n) async {
    await Repo.instance.markNotificationRead(n.id);
    final cardId = n.data['membership_id'];
    if (cardId != null && mounted) {
      await context.push('/card/$cardId'); // แจ้งเตือนเรื่องแต้ม → เปิดบัตรใบนั้น
    }
    if (mounted) setState(() => _version++);
  }

  IconData _icon(String type) => switch (type) {
        'reward_ready' => Icons.card_giftcard,
        'earn' => Icons.add_circle_outline,
        'redeem' => Icons.redeem,
        'shop_status' || 'shop_pending' => Icons.storefront,
        _ => Icons.campaign_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('การแจ้งเตือน'),
        actions: [TextButton(onPressed: _readAll, child: const Text('อ่านทั้งหมด'))],
      ),
      body: AsyncView<List<AppNotification>>(
        key: ValueKey(_version),
        load: Repo.instance.getNotifications,
        builder: (context, list, reload) {
          if (list.isEmpty) {
            return const EmptyView(icon: Icons.notifications_none, message: 'ยังไม่มีการแจ้งเตือน');
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = list[i];
                return ListTile(
                  leading: CircleAvatar(child: Icon(_icon(n.type))),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.w700)),
                  subtitle: Text('${n.body}\n${timeAgo(n.createdAt)}'),
                  isThreeLine: true,
                  trailing: n.isRead ? null : Icon(Icons.circle, size: 10, color: Theme.of(context).colorScheme.primary),
                  onTap: () => _open(n),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
