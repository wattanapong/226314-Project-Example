import 'json_utils.dart';

/// ข้อความในกล่องแจ้งเตือนของแอป (server บันทึกทุกครั้งที่ส่ง push)
class AppNotification {
  final int id;
  final String title;
  final String body;
  final Map<String, dynamic> data; // เช่น {type: reward_ready, membership_id: 5}
  final DateTime? readAt;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.data = const {},
    this.readAt,
    required this.createdAt,
  });

  bool get isRead => readAt != null;
  String get type => (data['type'] ?? '').toString();

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: asInt(json['id']),
        title: json['title'] as String,
        body: json['body'] as String,
        data: (json['data'] as Map<String, dynamic>?) ?? const {},
        readAt: asDateOrNull(json['read_at']),
        createdAt: asDate(json['created_at']),
      );

  AppNotification markRead() => AppNotification(
        id: id,
        title: title,
        body: body,
        data: data,
        readAt: readAt ?? DateTime.now(),
        createdAt: createdAt,
      );
}
