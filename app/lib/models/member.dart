import 'json_utils.dart';

/// สิทธิ์ในระบบ (ตรงกับ role ใน server)
enum Role { admin, seller, customer }

extension RoleLabel on Role {
  String get label => switch (this) {
        Role.admin => 'ผู้ดูแลระบบ',
        Role.seller => 'ผู้ขาย',
        Role.customer => 'ลูกค้า',
      };
}

Role roleFromString(String? value) =>
    Role.values.firstWhere((r) => r.name == value, orElse: () => Role.customer);

/// ผู้ใช้ 1 คน – `memberCode` ใช้สร้าง QR ให้ผู้ขายสแกน
class Member {
  final int id;
  final String name;
  final String email;
  final String? phone; // ไม่บังคับ → nullable
  final Role role;
  final String memberCode;
  final bool isActive;

  const Member({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role = Role.customer,
    required this.memberCode,
    this.isActive = true,
  });

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: asInt(json['id']),
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String?,
        role: roleFromString(json['role'] as String?),
        memberCode: (json['member_code'] ?? '') as String,
        isActive: json['is_active'] != false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.name,
        'member_code': memberCode,
        'is_active': isActive,
      };

  Member copyWith({String? name, String? phone, Role? role, bool? isActive}) => Member(
        id: id,
        name: name ?? this.name,
        email: email,
        phone: phone ?? this.phone,
        role: role ?? this.role,
        memberCode: memberCode,
        isActive: isActive ?? this.isActive,
      );
}
