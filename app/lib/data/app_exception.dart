/// error ที่ข้อความพร้อมแสดงให้ผู้ใช้อ่าน (เช่น "อีเมลหรือรหัสผ่านไม่ถูกต้อง")
class AppException implements Exception {
  final String message;
  final int? statusCode;
  const AppException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}
