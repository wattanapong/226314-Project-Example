import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/admin_stats.dart';
import '../../utils/format.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ดูแลระบบ] ภาพรวมระบบ
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ภาพรวมระบบ'),
        actions: [
          IconButton(
            tooltip: 'ส่งประกาศ',
            icon: const Icon(Icons.campaign_outlined),
            onPressed: () => context.push('/admin/broadcast'),
          ),
        ],
      ),
      body: AsyncView<AdminStats>(
        load: Repo.instance.getAdminStats,
        builder: (context, s, reload) => RefreshIndicator(
          onRefresh: reload,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // จอกว้าง (แท็บเล็ต/แนวนอน) แสดง 4 คอลัมน์, มือถือแนวตั้ง 2 คอลัมน์
              final columns = constraints.maxWidth > 600 ? 4 : 2;
              return GridView.count(
                padding: const EdgeInsets.all(16),
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  StatCard(label: 'ผู้ใช้ทั้งหมด', value: number(s.users), icon: Icons.people),
                  StatCard(label: 'ผู้ขาย', value: number(s.sellers), icon: Icons.storefront),
                  StatCard(label: 'ร้านที่เปิด', value: number(s.shopsApproved), icon: Icons.check_circle, color: Colors.green),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.go('/admin/shops'), // ไปแท็บร้านค้า
                    child: StatCard(label: 'ร้านรออนุมัติ', value: number(s.shopsPending), icon: Icons.pending_actions, color: Colors.orange),
                  ),
                  StatCard(label: 'บัตรสะสมแต้ม', value: number(s.cards), icon: Icons.style),
                  StatCard(label: 'รายการ 7 วัน', value: number(s.tx7d), icon: Icons.receipt_long),
                  StatCard(label: 'แต้มที่ให้', value: number(s.pointsEarned), icon: Icons.add_circle_outline),
                  StatCard(label: 'แต้มที่แลก', value: number(s.pointsRedeemed), icon: Icons.card_giftcard, color: Colors.pink),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
