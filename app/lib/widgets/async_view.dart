import 'package:flutter/material.dart';

import 'common.dart';

/// FutureBuilder ที่จัดการ 3 สถานะให้ครบ: กำลังโหลด / ผิดพลาด (กดลองใหม่) / มีข้อมูล
/// ใช้: AsyncView<List<Shop>>(load: () => Repo.instance.getShops(), builder: (context, shops, reload) => ...)
class AsyncView<T> extends StatefulWidget {
  const AsyncView({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future = widget.load(); // สร้าง Future ครั้งเดียว ไม่สร้างใหม่ทุก build()

  Future<void> _reload() async {
    final next = widget.load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // error แสดงผ่าน FutureBuilder แล้ว
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorView(message: '${snapshot.error}', onRetry: _reload);
        }
        return widget.builder(context, snapshot.data as T, _reload);
      },
    );
  }
}
