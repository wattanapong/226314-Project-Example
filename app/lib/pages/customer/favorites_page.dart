import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/local_db.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ลูกค้า] ร้านโปรด – เก็บใน SQLite ในเครื่อง (READ / UPDATE โน้ต / DELETE)
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  int _version = 0;

  void _reload() => setState(() => _version++);

  Future<void> _editNote(FavoriteShop f) async {
    final controller = TextEditingController(text: f.note);
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('โน้ต: ${f.name}'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(hintText: 'เช่น สั่งเผ็ดน้อย')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('บันทึก')),
        ],
      ),
    );
    controller.dispose();
    if (note == null) return;
    await LocalDb.instance.updateFavoriteNote(f.shopId, note); // UPDATE
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ร้านโปรด')),
      body: AsyncView<List<FavoriteShop>>(
        key: ValueKey(_version),
        load: LocalDb.instance.getFavorites, // READ
        builder: (context, list, reload) {
          if (list.isEmpty) {
            return const EmptyView(icon: Icons.favorite_border, message: 'ยังไม่มีร้านโปรด\nกดรูปหัวใจในหน้ารายละเอียดร้าน');
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final f = list[i];
              return Dismissible(
                key: ValueKey(f.shopId),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) async {
                  setState(() => list.removeAt(i)); // เอาออกจาก list ทันที (sync) ก่อน await
                  await LocalDb.instance.deleteFavorite(f.shopId); // DELETE
                  if (context.mounted) showMessage(context, 'นำ ${f.name} ออกจากร้านโปรดแล้ว');
                },
                child: ListTile(
                  leading: CategoryAvatar(f.category, size: 40),
                  title: Text(f.name),
                  subtitle: Text(f.note.isEmpty ? 'แตะดินสอเพื่อเพิ่มโน้ต' : f.note),
                  onTap: () => context.push('/shop/${f.shopId}'),
                  trailing: IconButton(icon: const Icon(Icons.edit_note), onPressed: () => _editNote(f)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
