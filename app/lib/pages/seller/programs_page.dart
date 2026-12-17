import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/program.dart';
import '../../models/results.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] กติกาสะสมแต้มของร้าน
class ProgramsPage extends StatefulWidget {
  const ProgramsPage({super.key, required this.shopId});
  final int shopId;

  @override
  State<ProgramsPage> createState() => _ProgramsPageState();
}

class _ProgramsPageState extends State<ProgramsPage> {
  int _version = 0;

  Future<void> _openForm([Program? program]) async {
    final saved = await context.push<bool>('/seller/shops/${widget.shopId}/programs/form', extra: program);
    if (saved == true && mounted) setState(() => _version++);
  }

  Future<void> _delete(int id, String name) async {
    final ok = await confirmDialog(context,
        title: 'ลบกติกา?', message: '$name\nแต้มสะสมของลูกค้าในกติกานี้จะถูกลบด้วย', ok: 'ลบ');
    if (!ok) return;
    await Repo.instance.deleteProgram(id);
    if (mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('กติกาแลกแต้ม')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มกติกา'),
      ),
      body: AsyncView<ShopDetail>(
        key: ValueKey(_version),
        load: () => Repo.instance.getShop(widget.shopId),
        builder: (context, d, reload) {
          if (d.programs.isEmpty) {
            return const EmptyView(icon: Icons.loyalty_outlined, message: 'ยังไม่มีกติกา\nเช่น ซื้อครบ 20 ไม้ แถม 1 ไม้');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: d.programs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final p = d.programs[i];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  leading: Icon(p.isActive ? Icons.loyalty : Icons.pause_circle_outline),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${p.ruleText}${p.isActive ? '' : '\n(ปิดใช้งาน)'}'),
                  onTap: () => _openForm(p),
                  trailing: IconButton(
                    tooltip: 'ลบ',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(p.id, p.name),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
