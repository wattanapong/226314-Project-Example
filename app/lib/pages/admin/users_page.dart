import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/loyalty_repository.dart';
import '../../models/member.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ผู้ดูแลระบบ] ผู้ใช้ทั้งหมด ค้นหา/กรองตามสิทธิ์
class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _search = TextEditingController();
  Role? _role;
  int _version = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ผู้ใช้')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(hintText: 'ค้นหาชื่อ อีเมล หรือรหัสสมาชิก', prefixIcon: Icon(Icons.search)),
              onSubmitted: (_) => setState(() => _version++),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final r in [null, ...Role.values])
                  ChoiceChip(
                    label: Text(r?.label ?? 'ทั้งหมด'),
                    selected: _role == r,
                    onSelected: (_) => setState(() {
                      _role = r;
                      _version++;
                    }),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<Member>>(
              key: ValueKey(_version),
              load: () => Repo.instance.getUsers(query: _search.text, role: _role),
              builder: (context, users, reload) {
                if (users.isEmpty) return const EmptyView(icon: Icons.person_search, message: 'ไม่พบผู้ใช้');
                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final u = users[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text(u.name.characters.first)),
                      title: Text(u.name, style: TextStyle(decoration: u.isActive ? null : TextDecoration.lineThrough)),
                      subtitle: Text('${u.email}\n${u.role.label} · ${u.memberCode}'),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final changed = await context.push<bool>('/admin/users/${u.id}', extra: u);
                        if (changed == true && mounted) setState(() => _version++);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
