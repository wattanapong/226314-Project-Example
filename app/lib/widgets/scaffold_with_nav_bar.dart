import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const NavItem(this.icon, this.selectedIcon, this.label);
}

/// โครงหน้าที่มีแถบเมนูล่าง ใช้กับ StatefulShellRoute (แต่ละแท็บจำสถานะ/ตำแหน่งเลื่อนของตัวเอง)
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({super.key, required this.shell, required this.items});

  final StatefulNavigationShell shell;
  final List<NavItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // แตะแท็บเดิมซ้ำ → กลับไปหน้าแรกของแท็บนั้น
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          for (final item in items)
            NavigationDestination(icon: Icon(item.icon), selectedIcon: Icon(item.selectedIcon), label: item.label),
        ],
      ),
    );
  }
}
